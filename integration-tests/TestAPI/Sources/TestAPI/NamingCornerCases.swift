/// <!-- FishyJoes.export(NamingCornerCases) -->
public enum NamingCornerCases {
    /// <!-- FishyJoes.export(class) -->
    public static let classValue = 7

    /// <!-- FishyJoes.export(_leadingUnderscore) -->
    public static let leadingUnderscoreValue = 13

    /// <!-- FishyJoes.export(__dunder__) -->
    public static let dunderValue = 17

    /// <!-- FishyJoes.export(from) -->
    public static func fromValue() -> String {
        "from"
    }

    /// <!-- FishyJoes.export(keywordArgs) -->
    public static func keywordArgs(`class`: Int, list: Int) -> Int {
        `class` + list
    }

    /// A type to test name shadowing
    /// <!-- FishyJoes.export(NamingCornerCases.Shade) -->
    public struct Shade: Hashable {
        public init() {}
    }

    /// <!-- FishyJoes.export(NamingCornerCases.ShadowBox) -->
    public enum ShadowBox: Hashable {
        case shade(shadeValue: Shade)
    }
}
