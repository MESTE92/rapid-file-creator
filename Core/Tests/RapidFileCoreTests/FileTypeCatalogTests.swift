import Foundation
import RapidFileCore
import Testing

private func builtIn(_ id: String) throws -> FileType {
    try #require(FileTypeCatalog.builtIn.first { $0.id == id })
}

private func matchedID(_ fileName: String, in types: [FileType] = FileTypeCatalog.builtIn) -> String? {
    FileTypeCatalog.match(fileName: fileName, in: types)?.id
}

private func custom(_ id: String, _ naming: FileType.Naming) -> FileType {
    FileType(id: id, label: id, naming: naming)
}

@Test func standardTypesInOrder() {
    #expect(FileTypeCatalog.builtIn.filter(\.isEnabled).map(\.id)
        == ["txt", "md", "log", "yaml", "json", ".env", "csv"])
    #expect(FileTypeCatalog.builtIn.filter { !$0.isEnabled }.map(\.id)
        == ["toml", "ini", "conf", "xml", "plist", ".gitignore", "Dockerfile", "docker-compose.yml",
            "sh", "py", "js", "ts", "html", "css", "sql", "swift"])
}

@Test func builtInTypesAreMarkedAndNamedAfterTheirID() {
    for type in FileTypeCatalog.builtIn {
        #expect(type.isBuiltIn)
        #expect(type.naming == .ext(type.id) || type.naming == .fixed(type.id))
    }
    #expect(FileTypeCatalog.builtIn.filter { $0.naming == .fixed($0.id) }.map(\.id)
        == [".env", ".gitignore", "Dockerfile", "docker-compose.yml"])
}

@Test func menuTitles() throws {
    #expect(try builtIn("txt").menuTitle == "Text (.txt)")
    #expect(try builtIn(".env").menuTitle == ".env")
}

@Test func onlyShellIsExecutable() {
    #expect(FileTypeCatalog.builtIn.filter(\.isExecutable).map(\.id) == ["sh"])
}

@Test func templates() throws {
    #expect(try builtIn("json").template == "{}\n")
    #expect(try builtIn("sh").template == "#!/bin/bash\n")
    #expect(try builtIn("txt").template == "")
    #expect(try builtIn("md").template == "")
    #expect(try builtIn(".env").template == "")

    let xml = try builtIn("xml").template
    #expect(throws: Never.self) { try XMLDocument(xmlString: xml) }
    let plist = Data(try builtIn("plist").template.utf8)
    let object = try PropertyListSerialization.propertyList(from: plist, format: nil)
    #expect((object as? [String: Any])?.isEmpty == true)

    let html = try builtIn("html").template
    #expect(html.contains("<!DOCTYPE html>"))
    #expect(html.contains("lang=\"en\""))
    #expect(html.contains("charset=\"utf-8\""))
    #expect(html.contains("name=\"viewport\""))
    #expect(html.contains("<title>Document</title>"))
}

@Test func matching() {
    #expect(matchedID("notes.MD") == "md")
    #expect(matchedID(".env") == ".env")
    #expect(matchedID("docker-compose.yml") == "docker-compose.yml")
    #expect(matchedID("x.unknown") == nil)
}

@Test func fixedNamesMatchExactlyAndBeforeExtensions() {
    let types = [custom("yml", .ext("yml"))] + FileTypeCatalog.builtIn
    #expect(matchedID("docker-compose.yml", in: types) == "docker-compose.yml")
    #expect(matchedID("Docker-Compose.yml", in: types) == "yml")
    #expect(matchedID("dockerfile") == nil)
}

@Test func longestExtensionWins() {
    let types = [custom("gz", .ext("gz")), custom("tar", .ext("tar.gz"))]
    #expect(matchedID("backup.TAR.GZ", in: types) == "tar")
    #expect(matchedID("backup.gz", in: types) == "gz")
}

@Test func nameWithoutBaseMatchesNoExtension() {
    #expect(matchedID(".txt") == nil)
    #expect(matchedID("txt") == nil)
}

@Test func codableRoundTrip() throws {
    let data = try JSONEncoder().encode(FileTypeCatalog.builtIn)
    #expect(try JSONDecoder().decode([FileType].self, from: data) == FileTypeCatalog.builtIn)
}
