import Foundation
import RapidFileCore
import Testing

@Suite struct TypeEditingTests {
    private func type(_ id: String, in settings: AppSettings) throws -> FileType {
        try #require(settings.types.first { $0.id == id })
    }

    @Test func existingExtensionIsADuplicate() {
        var settings = AppSettings.standard
        #expect(throws: AppSettings.TypeError.duplicate) {
            try settings.addType(label: "Mine", naming: .ext(".conf"), template: "")
        }
        #expect(throws: AppSettings.TypeError.duplicate) {
            try settings.addType(label: "Mine", naming: .ext("TXT"), template: "")
        }
        #expect(throws: AppSettings.TypeError.duplicate) {
            try settings.addType(label: "", naming: .fixed("dockerfile"), template: "")
        }
        #expect(settings == .standard)
    }

    @Test func ownTypeIsNormalizedEnabledAndAppended() throws {
        var settings = AppSettings.standard
        try settings.addType(label: " Terraform ", naming: .ext(" .tf "), template: "# tf\n")
        let added = try #require(settings.types.last)
        #expect(added.label == "Terraform")
        #expect(added.naming == .ext("tf"))
        #expect(added.template == "# tf\n")
        #expect(added.isEnabled && !added.isBuiltIn && !added.isExecutable)
        #expect(UUID(uuidString: added.id) != nil)
    }

    @Test func fixedNameIsItsOwnLabel() throws {
        var settings = AppSettings.standard
        try settings.addType(label: "", naming: .fixed(" Makefile "), template: "")
        let added = try #require(settings.types.last)
        #expect(added.label == "Makefile")
        #expect(added.naming == .fixed("Makefile"))
    }

    @Test func badInputIsRejected() {
        var settings = AppSettings.standard
        #expect(throws: AppSettings.TypeError.emptyLabel) {
            try settings.addType(label: "  ", naming: .ext("tf"), template: "")
        }
        let tooLong = String(repeating: "a", count: 254)
        for ext in ["", " . ", "a/b", "a:b", tooLong] {
            #expect(throws: AppSettings.TypeError.invalidExtension) {
                try settings.addType(label: "X", naming: .ext(ext), template: "")
            }
        }
        for name in ["", "..", "a/b"] {
            #expect(throws: AppSettings.TypeError.invalidExtension) {
                try settings.addType(label: "", naming: .fixed(name), template: "")
            }
        }
        #expect(settings == .standard)
    }

    @Test func findsTheTypeThatHasTheName() throws {
        let settings = AppSettings.standard
        #expect(settings.existingType(naming: .ext(" .HTML "))?.id == "html")
        #expect(settings.existingType(naming: .fixed(".ENV"))?.id == ".env")
        #expect(settings.existingType(naming: .ext("env")) == nil)
        #expect(settings.existingType(naming: .ext("tf")) == nil)
    }

    @Test func onlyOwnTypesCanBeDeleted() throws {
        var settings = AppSettings.standard
        settings.deleteType(id: "html")
        #expect(settings == .standard)
        try settings.addType(label: "Terraform", naming: .ext("tf"), template: "")
        settings.deleteType(id: try #require(settings.types.last).id)
        #expect(settings == .standard)
    }

    @Test func movingChangesTheOrder() {
        var settings = AppSettings.standard
        let ids = settings.types.map(\.id)
        settings.moveTypes(from: [0], to: 3)
        #expect(settings.types.prefix(3).map(\.id) == [ids[1], ids[2], ids[0]])
        settings.moveTypes(from: [2], to: 0)
        #expect(settings.types.map(\.id) == ids)
        settings.moveTypes(from: [0, 2], to: ids.count)
        #expect(settings.types.suffix(2).map(\.id) == [ids[0], ids[2]])
        #expect(settings.types.count == ids.count)
    }

    @Test func movingByOneStopsAtTheEnds() {
        var settings = AppSettings.standard
        let ids = settings.types.map(\.id)
        settings.moveType(id: ids[0], by: -1)
        settings.moveType(id: ids[ids.count - 1], by: 1)
        #expect(settings == .standard)
        settings.moveType(id: ids[0], by: 1)
        #expect(settings.types.prefix(2).map(\.id) == [ids[1], ids[0]])
        settings.moveType(id: ids[0], by: -1)
        #expect(settings == .standard)
    }

    @Test func resetRestoresTheShippedTemplate() throws {
        var settings = AppSettings.standard
        let index = try #require(settings.types.firstIndex { $0.id == "html" })
        #expect(!settings.isTemplateChanged(id: "html"))
        settings.types[index].template = "changed"
        settings.types[index].label = "Page"
        #expect(settings.isTemplateChanged(id: "html"))
        settings.resetTemplate(id: "html")
        #expect(try type("html", in: settings).template == type("html", in: .standard).template)
        #expect(try type("html", in: settings).label == "Page")
    }

    @Test func ownTypesHaveNothingToReset() throws {
        var settings = AppSettings.standard
        try settings.addType(label: "Terraform", naming: .ext("tf"), template: "x")
        let id = try #require(settings.types.last).id
        #expect(!settings.isTemplateChanged(id: id))
        settings.resetTemplate(id: id)
        #expect(settings.types.last?.template == "x")
    }

    @Test func emptyLabelKeepsTheLastValidOne() throws {
        var settings = AppSettings.standard
        let done1 = settings.renameType(id: "txt", to: "  ")
        #expect(!done1)
        #expect(try type("txt", in: settings).label == "Text")
        let done2 = settings.renameType(id: "txt", to: " Notes ")
        #expect(done2)
        #expect(try type("txt", in: settings).label == "Notes")
    }

    @Test func fixedNamesCannotBeRenamed() throws {
        var settings = AppSettings.standard
        let done3 = settings.renameType(id: ".env", to: "Secrets")
        #expect(!done3)
        #expect(settings == .standard)
    }

    @Test func aLabelFieldLeftEmptyKeepsTheLabelFromBeforeEditing() throws {
        var settings = AppSettings.standard
        // Deleted letter by letter.
        for typed in ["Tex", "Te", "T", ""] {
            settings.editLabel(id: "txt", to: typed, startedWith: "Text")
        }
        #expect(settings == .standard)
        settings.editLabel(id: "txt", to: "N", startedWith: "Text")
        #expect(try type("txt", in: settings).label == "N")
        settings.editLabel(id: "txt", to: "  ", startedWith: "Text")
        #expect(settings == .standard)
    }

    @Test func theFirstAndLastTypeCannotMoveFurther() {
        let settings = AppSettings.standard
        let ids = settings.types.map(\.id)
        #expect(!settings.canMoveType(id: ids[0], by: -1))
        #expect(settings.canMoveType(id: ids[0], by: 1))
        #expect(settings.canMoveType(id: ids[ids.count - 1], by: -1))
        #expect(!settings.canMoveType(id: ids[ids.count - 1], by: 1))
        #expect(!settings.canMoveType(id: "none", by: 1))
    }
}
