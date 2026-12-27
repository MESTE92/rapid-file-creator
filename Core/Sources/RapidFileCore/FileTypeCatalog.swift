/// The file types that ship with the app.
public enum FileTypeCatalog {
    /// Built-in types in menu order. Only the standard group is enabled at first.
    public static let builtIn: [FileType] = [
        // Standard
        byExtension("txt", "Text"),
        byExtension("md", "Markdown"),
        byExtension("log", "Log"),
        byExtension("yaml", "YAML"),
        byExtension("json", "JSON", template: "{}\n"),
        byName(".env", isEnabled: true),
        byExtension("csv", "CSV"),
        // Configuration
        byExtension("toml", "TOML", isEnabled: false),
        byExtension("ini", "INI", isEnabled: false),
        byExtension("conf", "Config", isEnabled: false),
        byExtension("xml", "XML", template: xmlTemplate, isEnabled: false),
        byExtension("plist", "Property List", template: plistTemplate, isEnabled: false),
        byName(".gitignore"),
        byName("Dockerfile"),
        byName("docker-compose.yml"),
        // Scripts and code
        byExtension("sh", "Shell", template: "#!/bin/bash\n", isExecutable: true, isEnabled: false),
        byExtension("py", "Python", isEnabled: false),
        byExtension("js", "JavaScript", isEnabled: false),
        byExtension("ts", "TypeScript", isEnabled: false),
        byExtension("html", "HTML", template: htmlTemplate, isEnabled: false),
        byExtension("css", "CSS", isEnabled: false),
        byExtension("sql", "SQL", isEnabled: false),
        byExtension("swift", "Swift", isEnabled: false),
    ]

    /// Finds the type for a complete file name. Fixed names must match exactly and take
    /// precedence; extensions ignore case, and the longest matching one wins.
    public static func match(fileName: String, in types: [FileType]) -> FileType? {
        if let type = types.first(where: { $0.naming == .fixed(fileName) }) {
            return type
        }
        let name = fileName.lowercased()
        let candidates = types.compactMap { type -> (type: FileType, length: Int)? in
            guard case .ext(let ext) = type.naming, !ext.isEmpty else { return nil }
            let suffix = "." + ext.lowercased()
            // The name needs a base name in front of the extension.
            guard name.hasSuffix(suffix), name.utf8.count > suffix.utf8.count else { return nil }
            return (type, suffix.utf8.count)
        }
        return candidates.max { $0.length < $1.length }?.type
    }

    private static func byExtension(
        _ ext: String,
        _ label: String,
        template: String = "",
        isExecutable: Bool = false,
        isEnabled: Bool = true
    ) -> FileType {
        FileType(
            id: ext, label: label, naming: .ext(ext), template: template,
            isExecutable: isExecutable, isEnabled: isEnabled, isBuiltIn: true)
    }

    private static func byName(_ name: String, isEnabled: Bool = false) -> FileType {
        FileType(id: name, label: name, naming: .fixed(name), isEnabled: isEnabled, isBuiltIn: true)
    }

    private static let xmlTemplate = """
        <?xml version="1.0" encoding="UTF-8"?>
        <root/>

        """

    private static let plistTemplate = """
        <?xml version="1.0" encoding="UTF-8"?>
        <!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
        <plist version="1.0">
        <dict/>
        </plist>

        """

    private static let htmlTemplate = """
        <!DOCTYPE html>
        <html lang="en">
        <head>
            <meta charset="utf-8">
            <meta name="viewport" content="width=device-width, initial-scale=1">
            <title>Document</title>
        </head>
        <body>
        </body>
        </html>

        """
}
