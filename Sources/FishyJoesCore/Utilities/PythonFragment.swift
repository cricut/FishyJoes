// A SourceFragment specialized for python code. Since python imports are diretory-relative, it needs extra info to track where the file will end up and import things correctly.
class PythonFragment: SourceFragment {
    /// Path to output destination from package root
    let pathFromRoot: [String]

    /// path ".", "..", etc. for importing from the root of the package
    var rootImportName: String {
        String(repeating: ".", count: pathFromRoot.count)
    }

    required init(packageRoot: String, name: String, createIntermediateDirectories: Bool = false) {
        self.pathFromRoot = name.split(separator: "/").map(String.init)
        super.init(destinationPath: "\(packageRoot)/\(name)", createIntermediateDirectories: createIntermediateDirectories)
    }
}
