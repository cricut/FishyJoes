//! Drives every case of the RustProbe module through the generated Rust bindings.
//! `probe-tests` runs the checks; `probe-tests trap` calls a Swift function that traps.
use rustprobe::fishyjoes::{block_on, AsyncFn2, Data, IotaError};
use rustprobe::{ProbeBox, ProbeError, ProbeLink, ProbePoint};

fn check(name: &str, ok: bool, detail: impl std::fmt::Debug) {
    println!("{} {name}: {detail:?}", if ok { "PASS" } else { "FAIL" });
    if !ok {
        std::process::exit(1);
    }
}

fn main() -> Result<(), IotaError> {
    let b = ProbeBox::create()?;
    if std::env::args().nth(1).as_deref() == Some("trap") {
        println!("calling trapOnShort(\"abc\")");
        let r = b.trap_on_short(&"abc".to_string());
        println!("returned {r:?} (no trap?)");
        return Ok(());
    }

    // struct with an optional field, array return
    b.add(&ProbePoint { x: 1.5, label: Some("a".into()) })?;
    let n = b.add(&ProbePoint { x: -2.0, label: None })?;
    let all = b.all()?;
    check("struct + array", n == 2 && all.len() == 2 && all[0].label.as_deref() == Some("a") && all[1].label.is_none() && all[1].x == -2.0, &all);

    // enum with and without payload, both directions
    let e0 = b.make_error(&0)?;
    let e5 = b.make_error(&5)?;
    check("enum from Swift", matches!(e0, ProbeError::TimedOut) && matches!(&e5, ProbeError::Failed(r, 5) if r == "code 5"), (&e0, &e5));
    let d = b.describe(&ProbeError::Failed("boom".into(), 7))?;
    check("enum to Swift", d == "failed: boom (7)", &d);

    // thrown Swift error
    let thrown = b.must_be_positive(&-3);
    check("Swift throws -> Err", matches!(&thrown, Err(e) if e.message.contains("not positive")), &thrown);
    check("no throw -> Ok", b.must_be_positive(&4)? == 4, 4);

    // Data both ways
    let rev = b.reverse(&Data(vec![1, 2, 3]))?;
    check("Data", rev.0 == vec![3, 2, 1], &rev);

    // async Swift method awaited from Rust
    let later = block_on(b.echo_later(&"hi".into(), &20))?;
    check("async method", later == "later: hi", &later);

    // Rust async closure called and awaited by Swift (the GenericPhysicalConnection shape)
    let link = ProbeLink::create(
        &"probe".into(),
        &AsyncFn2::new(|data: Data, timeout: Option<usize>| async move {
            match timeout {
                Some(0) => Ok(Err(ProbeError::TimedOut)),
                Some(1) => Err(IotaError::new("host write failed")),
                _ => Ok(Ok(data.len() as isize)),
            }
        }),
    )?;
    check("by-reference struct field", link.name()? == "probe", link.name()?);
    let wrote = block_on(link.send(&Data(vec![0; 180]), &Some(5000)))?;
    check("closure -> Ok(Ok)", wrote == 180, wrote);
    let typed = block_on(link.send(&Data(vec![1]), &Some(0)));
    check("closure -> Ok(Err(ProbeError))", matches!(&typed, Err(e) if e.message.contains("timedOut")), &typed);
    let thrown = block_on(link.send(&Data(vec![1]), &Some(1)));
    check("closure throws", matches!(&thrown, Err(e) if e.message.contains("host write failed")), &thrown);

    // many calls, to catch leaks or races
    let t = std::time::Instant::now();
    for i in 0..10_000 {
        b.must_be_positive(&(i + 1))?;
    }
    println!("10,000 sync calls: {:?}", t.elapsed());
    let t = std::time::Instant::now();
    for _ in 0..2_000 {
        block_on(link.send(&Data(vec![0; 20]), &None))?;
    }
    println!("2,000 closure round trips (Rust -> Swift -> Rust future -> Swift -> Rust): {:?}", t.elapsed());
    println!("ALL PASS");
    Ok(())
}
