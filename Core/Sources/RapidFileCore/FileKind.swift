import Foundation

/// The five kinds of file the menu offers, in menu order. The raw value is the extension.
public enum FileKind: String, CaseIterable, Codable, Sendable {
    case txt, md, json, xml, yaml

    public var menuTitle: String {
        switch self {
        case .txt: "Text (.txt)"
        case .md: "Markdown (.md)"
        case .json: "JSON (.json)"
        case .xml: "XML (.xml)"
        case .yaml: "YAML (.yaml)"
        }
    }

    /// What a new file starts with. An empty JSON or XML file would not be valid.
    public var template: String {
        switch self {
        case .json: "{}\n"
        case .xml: "<?xml version=\"1.0\" encoding=\"UTF-8\"?>\n<root/>\n"
        case .txt, .md, .yaml: ""
        }
    }
}
