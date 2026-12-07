//! Host side of FishyJoes' Iota C ABI, for Rust. Spike quality.
//!
//! Iota is the C layer FishyJoes already uses for Dart and C#. Swift hands the host opaque
//! "foreign objects" and asks the host to create, copy, delete and describe them through
//! callbacks. Here a foreign object is a boxed `Arc<dyn Any>`: `new_ref` clones the Arc,
//! `delete_ref` drops the box. Typed values cross through the [`Iota`] trait, which generated
//! code implements for each exported struct, enum and class.
//!
//! Threading: Swift runs some work "on the env thread" (resolving futures, calling host
//! closures). It hands that work to [`schedule_thread_work`], which queues it for one worker
//! thread owned by this crate. Nothing on that thread ever blocks.

#![allow(clippy::missing_safety_doc)]

use std::any::Any;
use std::ffi::c_void;
use std::fmt;
use std::future::Future;
use std::pin::Pin;
use std::ptr::null_mut;
use std::sync::mpsc;
use std::sync::{Arc, Mutex, OnceLock};
use std::task::{Context, Poll, Wake, Waker};

pub type Obj = *mut c_void;
pub type Exn = *mut Obj;
pub type EnvRef = *mut c_void;
type Payload = Arc<dyn Any + Send + Sync>;

// ---------------------------------------------------------------------------------------------
// Swift entry points in libFishyJoesIotaRuntime
// ---------------------------------------------------------------------------------------------

type Raw = *const c_void;

extern "C" {
    fn FishyJoesCommonRuntime_Env_setup(new_ref: Raw, delete_ref: Raw, new_error: Raw, describe: Raw, schedule: Raw) -> EnvRef;
    fn FishyJoesCommonRuntime_runScheduledWork(env: EnvRef, context: *mut c_void, exn: Exn);
    fn FishyJoesCommonRuntime_AnyBox_setup(env: EnvRef, constructor: Raw, ref_getter: Raw);
    fn FishyJoesCommonRuntime_AnyBox_releaseRef(env: EnvRef, ptr: *mut c_void, exn: Exn);
    fn Swift_Bool_setup(env: EnvRef, t: Obj, f: Obj, value: Raw);
    fn Swift_Int8_setup(env: EnvRef, value: Raw, ctor: Raw);
    fn Swift_Int16_setup(env: EnvRef, value: Raw, ctor: Raw);
    fn Swift_Int32_setup(env: EnvRef, value: Raw, ctor: Raw);
    fn Swift_Int64_setup(env: EnvRef, value: Raw, ctor: Raw);
    fn Swift_Int_setup(env: EnvRef, value: Raw, ctor: Raw);
    fn Swift_UInt8_setup(env: EnvRef, value: Raw, ctor: Raw);
    fn Swift_UInt16_setup(env: EnvRef, value: Raw, ctor: Raw);
    fn Swift_UInt32_setup(env: EnvRef, value: Raw, ctor: Raw);
    fn Swift_UInt64_setup(env: EnvRef, value: Raw, ctor: Raw);
    fn Swift_UInt_setup(env: EnvRef, value: Raw, ctor: Raw);
    fn Swift_Float_setup(env: EnvRef, value: Raw, ctor: Raw);
    fn Swift_Double_setup(env: EnvRef, value: Raw, ctor: Raw);
    fn Swift_String_setup(env: EnvRef, length: Raw, utf16: Raw, ctor: Raw);
    fn Foundation_Data_setup(env: EnvRef, length: Raw, bytes: Raw, ctor: Raw);
    fn FishyJoesCommonRuntime_collection_setup(env: EnvRef, name: *const u16, length: Raw, values: Raw, ctor: Raw, ctx: *mut c_void, exn: Exn);
    fn FishyJoesCommonRuntime_ResultConverter_setup(env: EnvRef, name: *const u16, get_contents: Raw, ctor: Raw, ctx: *mut c_void);
    fn FishyJoesCommonRuntime_FutureConverter_setup(env: EnvRef, name: *const u16, ctor: Raw, sink: Raw, resolve: Raw, reject: Raw, ctx: *mut c_void, exn: Exn);
    fn FishyJoesCommonRuntime_FutureConverter_invokeSinkHandler(env: EnvRef, context: Obj, success: u32, result: Obj, exn: Exn);
    fn FishyJoesCommonRuntime_FunctionConverter_setup(env: EnvRef, name: *const u16, ctor: Raw, invoke: Raw, ctx: *mut c_void, exn: Exn);
}

extern "C" {
    fn malloc(size: usize) -> *mut c_void;
}

// ---------------------------------------------------------------------------------------------
// Foreign objects
// ---------------------------------------------------------------------------------------------

pub fn new_obj<T: Any + Send + Sync>(value: T) -> Obj {
    Box::into_raw(Box::new(Arc::new(value) as Payload)) as Obj
}

unsafe fn payload<'a>(o: Obj) -> &'a Payload {
    &*(o as *const Payload)
}

/// Borrow the Rust value inside a foreign object.
pub unsafe fn get<'a, T: Any>(o: Obj) -> &'a T {
    assert!(!o.is_null(), "FishyJoes: null object where a {} was expected", std::any::type_name::<T>());
    payload(o)
        .downcast_ref::<T>()
        .unwrap_or_else(|| panic!("FishyJoes: object is not a {}", std::any::type_name::<T>()))
}

pub extern "C" fn new_ref(o: Obj) -> Obj {
    if o.is_null() {
        return o;
    }
    unsafe { Box::into_raw(Box::new(payload(o).clone())) as Obj }
}

pub extern "C" fn delete_ref(o: Obj) {
    if !o.is_null() {
        unsafe { drop(Box::from_raw(o as *mut Payload)) }
    }
}

/// An owned reference to a foreign object. Dropping it deletes the reference.
pub struct Owned(pub Obj);
unsafe impl Send for Owned {}
unsafe impl Sync for Owned {}
impl Owned {
    pub fn into_raw(self) -> Obj {
        let o = self.0;
        std::mem::forget(self);
        o
    }
}
impl Clone for Owned {
    fn clone(&self) -> Self {
        Owned(new_ref(self.0))
    }
}
impl Drop for Owned {
    fn drop(&mut self) {
        delete_ref(self.0)
    }
}
impl fmt::Debug for Owned {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "Owned({:p})", self.0)
    }
}

/// A Swift object (class instance, closure context) retained by a foreign object.
pub struct SwiftRef(pub *mut c_void);
unsafe impl Send for SwiftRef {}
unsafe impl Sync for SwiftRef {}
impl Drop for SwiftRef {
    fn drop(&mut self) {
        let mut exn: Obj = null_mut();
        unsafe { FishyJoesCommonRuntime_AnyBox_releaseRef(env(), self.0, &mut exn) };
        report_exn("release", exn);
    }
}

/// The error object Swift asks the host to create for a thrown Swift error.
#[derive(Clone, Debug)]
pub struct ErrorObj(pub String);

/// Anything Swift threw, or a host error passed back through Swift.
#[derive(Clone, Debug)]
pub struct IotaError {
    pub message: String,
}
impl IotaError {
    pub fn new(message: impl Into<String>) -> Self {
        IotaError { message: message.into() }
    }
    /// Consumes `o`.
    pub unsafe fn take(o: Obj) -> Self {
        let e = IotaError::new(describe_obj(o));
        delete_ref(o);
        e
    }
}
impl fmt::Display for IotaError {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(&self.message)
    }
}
impl std::error::Error for IotaError {}

fn describe_obj(o: Obj) -> String {
    if o.is_null() {
        return "<nil>".into();
    }
    let p = unsafe { payload(o) };
    if let Some(e) = p.downcast_ref::<ErrorObj>() {
        e.0.clone()
    } else if let Some(s) = p.downcast_ref::<String>() {
        s.clone()
    } else if let Some(s) = p.downcast_ref::<Mutex<Box<dyn fmt::Debug + Send>>>() {
        format!("{:?}", s.lock().unwrap())
    } else {
        "<host object>".into()
    }
}

fn report_exn(context: &str, exn: Obj) {
    if !exn.is_null() {
        let e = unsafe { IotaError::take(exn) };
        eprintln!("[fishyjoes] {context}: {e}");
    }
}

/// Run a callback body for Swift; a panic becomes a Swift error instead of aborting the app.
pub fn guard<R: Copy>(exn: Exn, body: impl FnOnce() -> R) -> R {
    match std::panic::catch_unwind(std::panic::AssertUnwindSafe(body)) {
        Ok(r) => r,
        Err(panic) => {
            let msg = panic
                .downcast_ref::<String>()
                .cloned()
                .or_else(|| panic.downcast_ref::<&str>().map(|s| s.to_string()))
                .unwrap_or_else(|| "panic in Rust callback".into());
            if !exn.is_null() {
                unsafe { *exn = new_obj(ErrorObj(msg)) };
            } else {
                eprintln!("[fishyjoes] panic with nowhere to report it: {msg}");
            }
            unsafe { std::mem::zeroed() }
        }
    }
}

pub fn utf16z(s: &str) -> Vec<u16> {
    s.encode_utf16().chain(std::iter::once(0)).collect()
}

// ---------------------------------------------------------------------------------------------
// Env and the work thread
// ---------------------------------------------------------------------------------------------

struct EnvPtr(EnvRef);
unsafe impl Send for EnvPtr {}
unsafe impl Sync for EnvPtr {}
static ENV: OnceLock<EnvPtr> = OnceLock::new();

enum Job {
    Swift(usize),
    Rust(Box<dyn FnOnce() + Send>),
}
static WORKER: OnceLock<Mutex<mpsc::Sender<Job>>> = OnceLock::new();

pub fn env() -> EnvRef {
    ENV.get().expect("fishyjoes_runtime::init() not called").0
}

/// Queue work for the env thread.
pub fn post(f: impl FnOnce() + Send + 'static) {
    let _ = WORKER.get().expect("not initialised").lock().unwrap().send(Job::Rust(Box::new(f)));
}

extern "C" fn new_error_cb(msg: *const u16) -> Obj {
    let mut len = 0;
    unsafe {
        while *msg.add(len) != 0 {
            len += 1;
        }
        new_obj(ErrorObj(String::from_utf16_lossy(std::slice::from_raw_parts(msg, len))))
    }
}

extern "C" fn describe_cb(o: Obj) -> *mut c_void {
    let s = describe_obj(o);
    unsafe {
        let p = malloc(s.len() + 1) as *mut u8;
        std::ptr::copy_nonoverlapping(s.as_ptr(), p, s.len());
        *p.add(s.len()) = 0;
        p as *mut c_void
    }
}

extern "C" fn schedule_thread_work(_env: EnvRef, ctx: *mut c_void) {
    let _ = WORKER.get().expect("not initialised").lock().unwrap().send(Job::Swift(ctx as usize));
}

/// Creates the Iota env, starts the work thread and sets up the built-in types. Idempotent.
pub fn init() {
    if ENV.get().is_some() {
        return;
    }
    static LOCK: Mutex<()> = Mutex::new(());
    let _g = LOCK.lock().unwrap();
    if ENV.get().is_some() {
        return;
    }
    let (tx, rx) = mpsc::channel::<Job>();
    WORKER.set(Mutex::new(tx)).ok();
    unsafe {
        let env = FishyJoesCommonRuntime_Env_setup(
            new_ref as Raw,
            delete_ref as Raw,
            new_error_cb as Raw,
            describe_cb as Raw,
            schedule_thread_work as Raw,
        );
        ENV.set(EnvPtr(env)).ok();
        std::thread::Builder::new()
            .name("fishyjoes-env".into())
            .spawn(move || {
                for job in rx {
                    match job {
                        Job::Swift(ctx) => {
                            let mut exn: Obj = null_mut();
                            FishyJoesCommonRuntime_runScheduledWork(self::env(), ctx as *mut c_void, &mut exn);
                            report_exn("scheduled work", exn);
                        }
                        Job::Rust(f) => f(),
                    }
                }
            })
            .expect("spawn env thread");

        FishyJoesCommonRuntime_AnyBox_setup(env, swift_ref_ctor as Raw, swift_ref_get as Raw);
        Swift_Bool_setup(env, new_obj(true), new_obj(false), bool_value as Raw);
        Swift_Int8_setup(env, prim_value::<i8> as Raw, prim_ctor::<i8> as Raw);
        Swift_Int16_setup(env, prim_value::<i16> as Raw, prim_ctor::<i16> as Raw);
        Swift_Int32_setup(env, prim_value::<i32> as Raw, prim_ctor::<i32> as Raw);
        Swift_Int64_setup(env, prim_value::<i64> as Raw, prim_ctor::<i64> as Raw);
        Swift_Int_setup(env, prim_value::<isize> as Raw, prim_ctor::<isize> as Raw);
        Swift_UInt8_setup(env, prim_value::<u8> as Raw, prim_ctor::<u8> as Raw);
        Swift_UInt16_setup(env, prim_value::<u16> as Raw, prim_ctor::<u16> as Raw);
        Swift_UInt32_setup(env, prim_value::<u32> as Raw, prim_ctor::<u32> as Raw);
        Swift_UInt64_setup(env, prim_value::<u64> as Raw, prim_ctor::<u64> as Raw);
        Swift_UInt_setup(env, prim_value::<usize> as Raw, prim_ctor::<usize> as Raw);
        Swift_Float_setup(env, prim_value::<f32> as Raw, prim_ctor::<f32> as Raw);
        Swift_Double_setup(env, prim_value::<f64> as Raw, prim_ctor::<f64> as Raw);
        Swift_String_setup(env, string_len as Raw, string_utf16 as Raw, string_ctor as Raw);
        Foundation_Data_setup(env, data_len as Raw, data_bytes as Raw, data_ctor as Raw);
    }
}

// ---------------------------------------------------------------------------------------------
// Built-in type callbacks
// ---------------------------------------------------------------------------------------------

/// Constructor Swift calls to hand the host a retained Swift object (class instance, Box).
pub extern "C" fn swift_ref_ctor(ptr: *mut c_void, exn: Exn) -> Obj {
    guard(exn, || new_obj(SwiftRef(ptr)))
}
extern "C" fn swift_ref_get(o: Obj, exn: Exn) -> *mut c_void {
    guard(exn, || unsafe { get::<SwiftRef>(o).0 })
}
extern "C" fn bool_value(o: Obj, exn: Exn) -> u8 {
    guard(exn, || unsafe { *get::<bool>(o) as u8 })
}
extern "C" fn prim_value<T: Copy + Any>(o: Obj, exn: Exn) -> T {
    guard(exn, || unsafe { *get::<T>(o) })
}
extern "C" fn prim_ctor<T: Copy + Any + Send + Sync>(v: T) -> Obj {
    new_obj(v)
}
extern "C" fn string_len(o: Obj, exn: Exn) -> isize {
    guard(exn, || unsafe { get::<String>(o).encode_utf16().count() as isize })
}
extern "C" fn string_utf16(o: Obj, out: *mut u16, exn: Exn) {
    guard(exn, || unsafe {
        for (i, u) in get::<String>(o).encode_utf16().enumerate() {
            *out.add(i) = u;
        }
    })
}
extern "C" fn string_ctor(units: *const u16, byte_len: isize, exn: Exn) -> Obj {
    guard(exn, || unsafe {
        let s = std::slice::from_raw_parts(units, byte_len as usize / 2);
        new_obj(String::from_utf16_lossy(s))
    })
}
extern "C" fn data_len(o: Obj, exn: Exn) -> i32 {
    guard(exn, || unsafe { get::<Data>(o).0.len() as i32 })
}
extern "C" fn data_bytes(o: Obj, out: *mut c_void, exn: Exn) {
    guard(exn, || unsafe {
        let d = &get::<Data>(o).0;
        std::ptr::copy_nonoverlapping(d.as_ptr(), out as *mut u8, d.len());
    })
}
extern "C" fn data_ctor(bytes: *const c_void, len: i32, exn: Exn) -> Obj {
    guard(exn, || unsafe {
        let v = if len == 0 { Vec::new() } else { std::slice::from_raw_parts(bytes as *const u8, len as usize).to_vec() };
        new_obj(Data(v))
    })
}

// ---------------------------------------------------------------------------------------------
// The Iota trait: how a Rust type crosses the C ABI
// ---------------------------------------------------------------------------------------------

/// `C` is the type in Swift's `@_cdecl` signatures (`Converter.CType`). The object form is used
/// inside generics (optionals, arrays, results, futures, closure arguments).
///
/// Ownership: `to_c`/`to_obj` create a new reference; `peek_*` read without consuming;
/// `take_*` read and consume.
pub trait Iota: Sized + Send + 'static {
    type C: Copy;
    fn to_c(&self) -> Self::C;
    unsafe fn peek_c(c: Self::C) -> Self;
    unsafe fn release_c(c: Self::C);
    fn to_obj(&self) -> Obj;
    unsafe fn peek_obj(o: Obj) -> Self;
    unsafe fn take_c(c: Self::C) -> Self {
        let v = Self::peek_c(c);
        Self::release_c(c);
        v
    }
    unsafe fn take_obj(o: Obj) -> Self {
        let v = Self::peek_obj(o);
        delete_ref(o);
        v
    }
}

#[macro_export]
macro_rules! iota_object_c {
    () => {
        type C = $crate::Obj;
        fn to_c(&self) -> $crate::Obj {
            $crate::Iota::to_obj(self)
        }
        unsafe fn peek_c(c: $crate::Obj) -> Self {
            <Self as $crate::Iota>::peek_obj(c)
        }
        unsafe fn release_c(c: $crate::Obj) {
            $crate::delete_ref(c)
        }
    };
}

macro_rules! prim {
    ($($t:ty),*) => {$(
        impl Iota for $t {
            type C = $t;
            fn to_c(&self) -> $t { *self }
            unsafe fn peek_c(c: $t) -> Self { c }
            unsafe fn release_c(_: $t) {}
            fn to_obj(&self) -> Obj { new_obj(*self) }
            unsafe fn peek_obj(o: Obj) -> Self { *get::<$t>(o) }
        }
    )*};
}
prim!(i8, i16, i32, i64, isize, u8, u16, u32, u64, usize, f32, f64);

impl Iota for bool {
    type C = u8;
    fn to_c(&self) -> u8 {
        *self as u8
    }
    unsafe fn peek_c(c: u8) -> Self {
        c != 0
    }
    unsafe fn release_c(_: u8) {}
    fn to_obj(&self) -> Obj {
        new_obj(*self)
    }
    unsafe fn peek_obj(o: Obj) -> Self {
        *get::<bool>(o)
    }
}

impl Iota for () {
    type C = ();
    fn to_c(&self) {}
    unsafe fn peek_c(_: ()) {}
    unsafe fn release_c(_: ()) {}
    fn to_obj(&self) -> Obj {
        null_mut()
    }
    unsafe fn peek_obj(_: Obj) {}
}

impl Iota for String {
    iota_object_c!();
    fn to_obj(&self) -> Obj {
        new_obj(self.clone())
    }
    unsafe fn peek_obj(o: Obj) -> Self {
        get::<String>(o).clone()
    }
}

/// Swift `Data`. A newtype so it can't be confused with `[UInt8]`.
#[derive(Clone, Debug, Default, PartialEq, Eq)]
pub struct Data(pub Vec<u8>);
impl From<Vec<u8>> for Data {
    fn from(v: Vec<u8>) -> Self {
        Data(v)
    }
}
impl std::ops::Deref for Data {
    type Target = [u8];
    fn deref(&self) -> &[u8] {
        &self.0
    }
}
impl Iota for Data {
    iota_object_c!();
    fn to_obj(&self) -> Obj {
        new_obj(self.clone())
    }
    unsafe fn peek_obj(o: Obj) -> Self {
        get::<Data>(o).clone()
    }
}

impl<T: Iota> Iota for Option<T> {
    iota_object_c!();
    fn to_obj(&self) -> Obj {
        match self {
            None => null_mut(),
            Some(v) => v.to_obj(),
        }
    }
    unsafe fn peek_obj(o: Obj) -> Self {
        if o.is_null() {
            None
        } else {
            Some(T::peek_obj(o))
        }
    }
}

struct ArrayObj(Vec<Owned>);
impl<T: Iota> Iota for Vec<T> {
    iota_object_c!();
    fn to_obj(&self) -> Obj {
        new_obj(ArrayObj(self.iter().map(|v| Owned(v.to_obj())).collect()))
    }
    unsafe fn peek_obj(o: Obj) -> Self {
        get::<ArrayObj>(o).0.iter().map(|v| T::peek_obj(v.0)).collect()
    }
}

/// Swift `Dictionary`, as key/value pairs in Swift's order (generated keys don't implement Hash or Eq).
#[derive(Clone, Debug, Default)]
pub struct Dict<K, V>(pub Vec<(K, V)>);
struct DictObj(Vec<(Owned, Owned)>);
impl<K: Iota, V: Iota> Iota for Dict<K, V> {
    iota_object_c!();
    fn to_obj(&self) -> Obj {
        new_obj(DictObj(self.0.iter().map(|(k, v)| (Owned(k.to_obj()), Owned(v.to_obj()))).collect()))
    }
    unsafe fn peek_obj(o: Obj) -> Self {
        Dict(get::<DictObj>(o).0.iter().map(|(k, v)| (K::peek_obj(k.0), V::peek_obj(v.0))).collect())
    }
}

struct ResultObj {
    ok: bool,
    contents: Owned,
}
impl<T: Iota, E: Iota> Iota for Result<T, E> {
    iota_object_c!();
    fn to_obj(&self) -> Obj {
        match self {
            Ok(v) => new_obj(ResultObj { ok: true, contents: Owned(v.to_obj()) }),
            Err(e) => new_obj(ResultObj { ok: false, contents: Owned(e.to_obj()) }),
        }
    }
    unsafe fn peek_obj(o: Obj) -> Self {
        let r = get::<ResultObj>(o);
        if r.ok {
            Ok(T::peek_obj(r.contents.0))
        } else {
            Err(E::peek_obj(r.contents.0))
        }
    }
}

/// Exported structs and enums: a value behind a mutex, so Swift's setters and mutating methods can
/// write back.
#[macro_export]
macro_rules! iota_value {
    ($t:ty) => {
        impl $crate::Iota for $t {
            $crate::iota_object_c!();
            fn to_obj(&self) -> $crate::Obj {
                $crate::new_obj(::std::sync::Mutex::new(self.clone()))
            }
            unsafe fn peek_obj(o: $crate::Obj) -> Self {
                $crate::get::<::std::sync::Mutex<$t>>(o).lock().unwrap().clone()
            }
        }
    };
}

/// Read or change the value inside an exported struct or enum's object.
pub unsafe fn with_value<T: Any, R>(o: Obj, f: impl FnOnce(&mut T) -> R) -> R {
    f(&mut get::<Mutex<T>>(o).lock().unwrap())
}

/// Exported classes: a newtype over an owned reference to the Swift instance.
#[macro_export]
macro_rules! iota_class {
    ($(#[$meta:meta])* $t:ident) => {
        $(#[$meta])*
        #[derive(Clone)]
        pub struct $t(pub $crate::Owned);
        impl ::std::fmt::Debug for $t {
            fn fmt(&self, f: &mut ::std::fmt::Formatter<'_>) -> ::std::fmt::Result {
                write!(f, concat!(stringify!($t), "({:p})"), (self.0).0)
            }
        }
        impl $crate::Iota for $t {
            $crate::iota_object_c!();
            fn to_obj(&self) -> $crate::Obj {
                $crate::new_ref((self.0).0)
            }
            unsafe fn peek_obj(o: $crate::Obj) -> Self {
                $t($crate::Owned($crate::new_ref(o)))
            }
        }
    };
}

/// Finish a synchronous call: Err if Swift threw, else take the created return value.
pub unsafe fn finish<T: Iota>(r: T::C, exn: Obj) -> Result<T, IotaError> {
    if !exn.is_null() {
        return Err(IotaError::take(exn));
    }
    Ok(T::take_c(r))
}

// ---------------------------------------------------------------------------------------------
// Generic converter setup (arrays, results, futures, closures). The callbacks are untyped; the
// name ties them to the converter Swift registered.
// ---------------------------------------------------------------------------------------------

const CTX: *mut c_void = 1 as *mut c_void; // Swift wants a non-null context pointer

pub fn setup_array(name: &str) {
    let n = utf16z(name);
    let mut exn: Obj = null_mut();
    unsafe {
        FishyJoesCommonRuntime_collection_setup(env(), n.as_ptr(), array_len as Raw, array_values as Raw, array_ctor as Raw, CTX, &mut exn)
    };
    report_exn(name, exn);
}
extern "C" fn array_len(_: *mut c_void, o: Obj, exn: Exn) -> i32 {
    guard(exn, || unsafe { get::<ArrayObj>(o).0.len() as i32 })
}
extern "C" fn array_values(_: *mut c_void, o: Obj, out: *mut Obj, exn: Exn) {
    guard(exn, || unsafe {
        for (i, v) in get::<ArrayObj>(o).0.iter().enumerate() {
            *out.add(i) = new_ref(v.0);
        }
    })
}
extern "C" fn array_ctor(_: *mut c_void, values: *const Obj, len: i32, exn: Exn) -> Obj {
    guard(exn, || unsafe {
        let items = (0..len as usize).map(|i| Owned(new_ref(*values.add(i)))).collect();
        new_obj(ArrayObj(items))
    })
}

/// Iota hands a dictionary over like an array of `length` pairs, keys and values interleaved.
pub fn setup_dictionary(name: &str) {
    let n = utf16z(name);
    let mut exn: Obj = null_mut();
    unsafe {
        FishyJoesCommonRuntime_collection_setup(env(), n.as_ptr(), dict_len as Raw, dict_values as Raw, dict_ctor as Raw, CTX, &mut exn)
    };
    report_exn(name, exn);
}
extern "C" fn dict_len(_: *mut c_void, o: Obj, exn: Exn) -> i32 {
    guard(exn, || unsafe { get::<DictObj>(o).0.len() as i32 })
}
extern "C" fn dict_values(_: *mut c_void, o: Obj, out: *mut Obj, exn: Exn) {
    guard(exn, || unsafe {
        for (i, (k, v)) in get::<DictObj>(o).0.iter().enumerate() {
            *out.add(2 * i) = new_ref(k.0);
            *out.add(2 * i + 1) = new_ref(v.0);
        }
    })
}
extern "C" fn dict_ctor(_: *mut c_void, values: *const Obj, len: i32, exn: Exn) -> Obj {
    guard(exn, || unsafe {
        let pairs = (0..len as usize).map(|i| (Owned(new_ref(*values.add(2 * i))), Owned(new_ref(*values.add(2 * i + 1))))).collect();
        new_obj(DictObj(pairs))
    })
}

pub fn setup_result(name: &str) {
    let n = utf16z(name);
    unsafe { FishyJoesCommonRuntime_ResultConverter_setup(env(), n.as_ptr(), result_contents as Raw, result_ctor as Raw, CTX) };
}
extern "C" fn result_contents(_: *mut c_void, o: Obj, is_success: *mut u8, exn: Exn) -> Obj {
    guard(exn, || unsafe {
        let r = get::<ResultObj>(o);
        *is_success = r.ok as u8;
        new_ref(r.contents.0)
    })
}
extern "C" fn result_ctor(_: *mut c_void, ok: u8, contents: Obj, exn: Exn) -> Obj {
    guard(exn, || new_obj(ResultObj { ok: ok != 0, contents: Owned(contents) }))
}

// --- Futures -----------------------------------------------------------------------------------

#[derive(Default)]
struct FutState {
    done: Option<(bool, Owned)>,
    wakers: Vec<Waker>,
    sinks: Vec<Owned>,
}

/// Shared by a future and its promise, whichever side created them.
#[derive(Default)]
pub struct FutureCell(Mutex<FutState>);

impl FutureCell {
    fn complete(&self, ok: bool, value: Owned) {
        let (wakers, sinks, value) = {
            let mut s = self.0.lock().unwrap();
            if s.done.is_some() {
                return;
            }
            s.done = Some((ok, value.clone()));
            (std::mem::take(&mut s.wakers), std::mem::take(&mut s.sinks), value)
        };
        for w in wakers {
            w.wake();
        }
        for sink in sinks {
            fire_sink(sink, ok, value.clone());
        }
    }
}

fn fire_sink(handler: Owned, ok: bool, value: Owned) {
    post(move || {
        let mut exn: Obj = null_mut();
        unsafe {
            FishyJoesCommonRuntime_FutureConverter_invokeSinkHandler(env(), handler.into_raw(), ok as u32, value.into_raw(), &mut exn)
        };
        report_exn("future handler", exn);
    });
}

pub fn setup_future(name: &str) {
    let n = utf16z(name);
    let mut exn: Obj = null_mut();
    unsafe {
        FishyJoesCommonRuntime_FutureConverter_setup(
            env(),
            n.as_ptr(),
            future_ctor as Raw,
            future_sink as Raw,
            future_resolve as Raw,
            future_reject as Raw,
            CTX,
            &mut exn,
        )
    };
    report_exn(name, exn);
}
extern "C" fn future_ctor(_: *mut c_void, out_promise: *mut Obj, exn: Exn) -> Obj {
    guard(exn, || unsafe {
        let cell = Arc::new(FutureCell::default());
        *out_promise = new_obj(cell.clone());
        new_obj(cell)
    })
}
extern "C" fn future_sink(_: *mut c_void, future: Obj, handler: Obj, exn: Exn) {
    guard(exn, || unsafe {
        let cell = get::<Arc<FutureCell>>(future);
        let mut s = cell.0.lock().unwrap();
        match &s.done {
            Some((ok, v)) => fire_sink(Owned(handler), *ok, v.clone()),
            None => s.sinks.push(Owned(handler)),
        }
    })
}
extern "C" fn future_resolve(_: *mut c_void, promise: Obj, result: Obj, exn: Exn) {
    guard(exn, || unsafe { get::<Arc<FutureCell>>(promise).complete(true, Owned(result)) })
}
extern "C" fn future_reject(_: *mut c_void, promise: Obj, error: Obj, exn: Exn) {
    guard(exn, || unsafe { get::<Arc<FutureCell>>(promise).complete(false, Owned(error)) })
}

/// A Swift async result, awaited from Rust. Holds no borrow, so it is `Send + 'static`.
pub struct IotaAwait<T> {
    cell: Option<Arc<FutureCell>>,
    _future: Option<Owned>,
    error: Option<IotaError>,
    _t: std::marker::PhantomData<fn() -> T>,
}

impl<T: Iota> IotaAwait<T> {
    /// Takes the future object a Swift async method returned (or its thrown error).
    pub unsafe fn new(future: Obj, exn: Obj) -> Self {
        if !exn.is_null() {
            return IotaAwait { cell: None, _future: None, error: Some(IotaError::take(exn)), _t: Default::default() };
        }
        let cell = get::<Arc<FutureCell>>(future).clone();
        IotaAwait { cell: Some(cell), _future: Some(Owned(future)), error: None, _t: Default::default() }
    }
}

impl<T: Iota> Future for IotaAwait<T> {
    type Output = Result<T, IotaError>;
    fn poll(mut self: Pin<&mut Self>, cx: &mut Context<'_>) -> Poll<Self::Output> {
        if let Some(e) = self.error.take() {
            return Poll::Ready(Err(e));
        }
        let cell = self.cell.as_ref().expect("polled after completion").clone();
        let mut s = cell.0.lock().unwrap();
        match &s.done {
            Some((true, v)) => Poll::Ready(Ok(unsafe { T::peek_obj(v.0) })),
            Some((false, e)) => Poll::Ready(Err(IotaError::new(describe_obj(e.0)))),
            None => {
                s.wakers.push(cx.waker().clone());
                Poll::Pending
            }
        }
    }
}

/// A Rust future handed to Swift: Swift sinks it and resumes when it completes.
pub fn future_obj<T: Iota>(fut: impl Future<Output = Result<T, IotaError>> + Send + 'static) -> Obj {
    let cell = Arc::new(FutureCell::default());
    let obj = new_obj(cell.clone());
    spawn(Box::pin(async move {
        match fut.await {
            Ok(v) => cell.complete(true, Owned(v.to_obj())),
            Err(e) => cell.complete(false, Owned(new_obj(ErrorObj(e.message)))),
        }
    }));
    obj
}

// --- Spawning Rust futures ---------------------------------------------------------------------

pub type BoxFuture<T> = Pin<Box<dyn Future<Output = T> + Send + 'static>>;
type Spawner = Box<dyn Fn(BoxFuture<()>) + Send + Sync>;
static SPAWNER: OnceLock<Spawner> = OnceLock::new();

/// Lets the app run host futures on its own executor (Tauri's tokio runtime, say). Without it each
/// future gets a thread.
pub fn set_spawner(f: impl Fn(BoxFuture<()>) + Send + Sync + 'static) {
    SPAWNER.set(Box::new(f)).ok();
}

fn spawn(f: BoxFuture<()>) {
    match SPAWNER.get() {
        Some(s) => s(f),
        None => {
            std::thread::spawn(move || block_on(f));
        }
    }
}

struct ThreadWaker(std::thread::Thread);
impl Wake for ThreadWaker {
    fn wake(self: Arc<Self>) {
        self.0.unpark()
    }
}

/// Minimal executor for tests and the default spawner.
pub fn block_on<F: Future>(f: F) -> F::Output {
    let waker = Waker::from(Arc::new(ThreadWaker(std::thread::current())));
    let mut cx = Context::from_waker(&waker);
    let mut f = std::pin::pin!(f);
    loop {
        if let Poll::Ready(v) = f.as_mut().poll(&mut cx) {
            return v;
        }
        std::thread::park();
    }
}

// --- Closures ----------------------------------------------------------------------------------

/// A host closure as Swift sees it: consumes its argument objects, returns a created object.
struct HostFn(Box<dyn Fn(&[Obj]) -> Result<Obj, IotaError> + Send + Sync>, usize);

pub fn setup_function(name: &str, arity: usize) {
    let n = utf16z(name);
    let mut exn: Obj = null_mut();
    unsafe {
        FishyJoesCommonRuntime_FunctionConverter_setup(env(), n.as_ptr(), swift_fn_ctor as Raw, host_fn_invoke as Raw, (arity + 1) as *mut c_void, &mut exn)
    };
    report_exn(name, exn);
}
extern "C" fn swift_fn_ctor(_: *mut c_void, swift_ref: *mut c_void, exn: Exn) -> Obj {
    // Swift closures handed to Rust. Kept alive, but calling them is not supported in this spike.
    guard(exn, || new_obj(SwiftRef(swift_ref)))
}
extern "C" fn host_fn_invoke(_: *mut c_void, f: Obj, args: *const Obj, exn: Exn) -> Obj {
    guard(exn, || unsafe {
        let hf = get::<HostFn>(f);
        let args = if hf.1 == 0 { &[][..] } else { std::slice::from_raw_parts(args, hf.1) };
        match (hf.0)(args) {
            Ok(o) => o,
            Err(e) => {
                *exn = new_obj(ErrorObj(e.message));
                null_mut()
            }
        }
    })
}

macro_rules! host_fns {
    ($(($sync:ident, $async_:ident, $n:literal, [$($p:ident $i:tt),*])),*) => {$(
        /// A Rust closure Swift can call.
        pub struct $sync<$($p,)* R>(pub Arc<dyn Fn($($p),*) -> Result<R, IotaError> + Send + Sync>);
        impl<$($p,)* R> Clone for $sync<$($p,)* R> { fn clone(&self) -> Self { Self(self.0.clone()) } }
        impl<$($p,)* R> fmt::Debug for $sync<$($p,)* R> { fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result { f.write_str(stringify!($sync)) } }
        impl<$($p: Iota,)* R: Iota> $sync<$($p,)* R> {
            pub fn new(f: impl Fn($($p),*) -> Result<R, IotaError> + Send + Sync + 'static) -> Self { Self(Arc::new(f)) }
        }
        impl<$($p: Iota,)* R: Iota> Iota for $sync<$($p,)* R> {
            iota_object_c!();
            #[allow(unused_variables)]
            fn to_obj(&self) -> Obj {
                let f = self.0.clone();
                new_obj(HostFn(Box::new(move |args: &[Obj]| unsafe {
                    f($($p::take_obj(args[$i])),*).map(|r| r.to_obj())
                }), $n))
            }
            unsafe fn peek_obj(_: Obj) -> Self { unimplemented!("calling Swift closures from Rust is not in this spike") }
        }

        /// A Rust async closure Swift can await.
        pub struct $async_<$($p,)* R>(pub Arc<dyn Fn($($p),*) -> BoxFuture<Result<R, IotaError>> + Send + Sync>);
        impl<$($p,)* R> Clone for $async_<$($p,)* R> { fn clone(&self) -> Self { Self(self.0.clone()) } }
        impl<$($p,)* R> fmt::Debug for $async_<$($p,)* R> { fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result { f.write_str(stringify!($async_)) } }
        impl<$($p: Iota,)* R: Iota> $async_<$($p,)* R> {
            pub fn new<Fut: Future<Output = Result<R, IotaError>> + Send + 'static>(f: impl Fn($($p),*) -> Fut + Send + Sync + 'static) -> Self {
                Self(Arc::new(move |$($p),*| Box::pin(f($($p),*))))
            }
        }
        impl<$($p: Iota,)* R: Iota> Iota for $async_<$($p,)* R> {
            iota_object_c!();
            #[allow(unused_variables)]
            fn to_obj(&self) -> Obj {
                let f = self.0.clone();
                new_obj(HostFn(Box::new(move |args: &[Obj]| unsafe {
                    Ok(future_obj(f($($p::take_obj(args[$i])),*)))
                }), $n))
            }
            unsafe fn peek_obj(_: Obj) -> Self { unimplemented!("calling Swift closures from Rust is not in this spike") }
        }
    )*};
}

#[allow(non_snake_case, unused_unsafe)]
mod fns {
    use super::*;
    host_fns!(
        (Fn0, AsyncFn0, 0, []),
        (Fn1, AsyncFn1, 1, [P0 0]),
        (Fn2, AsyncFn2, 2, [P0 0, P1 1]),
        (Fn3, AsyncFn3, 3, [P0 0, P1 1, P2 2])
    );
}
pub use fns::*;
