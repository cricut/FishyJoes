struct SwiftFormal: Hashable {
    let label: String?
    let name: String
    let type: BetterType
    let defaultValue: String?

    init(label: String?, name: String, type: BetterType, defaultValue: String? = nil) {
        self.label = label
        self.name = name
        self.type = type
        self.defaultValue = defaultValue
    }
}

extension SwiftFormal {
    /// Form of the label and name for a function declaration
    var labelAndName: String {
        var paramStr = ""
        if let label = label {
            if label != name {
                paramStr += label + " "
            }
        } else {
            paramStr += "_ "
        }
        paramStr += name
        return paramStr
    }

    /// Form of label for a function call
    var callLabel: String {
        label.map { "\($0.unescapedSwiftIdentifier): " } ?? ""
    }
}

extension SwiftFormal {
    func isMostlyEqual(other: SwiftFormal) -> Bool {
        let labelMatches = label == other.label
        let typeMatches = type == other.type

        return labelMatches &&
        typeMatches
    }
}
