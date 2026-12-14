import Foundation

@main
struct BindingTests {
    static func main() throws {
        let prefix = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: prefix) }
        let root = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        func load() throws -> Bindings {
            try Bindings(root: root, environment: ["WINEPREFIX": prefix.path])
        }
        var map = try load()
        precondition(map.actions.count > 60 && map.buttons.count == 14)
        precondition(map.actions.allSatisfy(map.valid))
        precondition(map.values["cancel"] == "BACKSPACE" && map.values["reload"] == "CTRL")
        for action in ["drive_gas", "drive_brake", "drive_left", "drive_right"] {
            precondition(map.values[action] == "NONE")
        }
        map.values["shoot_key"] = "F13"
        precondition(!map.valid("shoot_key"))
        map.values["shoot_key"] = "J, MOUSE4"
        map.values["pad_a"] = "B"
        map.values["pad_b"] = "A"
        try map.save()
        let saved = try load()
        precondition(saved.values == map.values)
        let fixture = "; comment\r\nsensitivity = 2\r\nMOVE_UP = R ; kept\r\npad_b = none\r\n"
        try fixture.write(to: map.file, atomically: true, encoding: .utf8)
        do { try map.save(); fatalError("Overwrote external changes") }
        catch CocoaError.fileWriteFileExists {}
        map = try load()
        precondition(map.values["pad_b"] == "NONE")
        map.values["move_up"] = map.defaults["move_up"]
        try map.save()
        let updated = try load()
        precondition(updated.original == fixture.replacingOccurrences(of: "MOVE_UP = R", with: "move_up = W"))
        precondition(updated.values["move_up"] == "W")

        // A change next to a different line ending must not swallow the following binding or tuning option.
        let mixed = "move_up = T\r\nmove_up = R\nmove_down = K\r\n; keep\nmove_left = J\nmouse_speed = 2"
        try mixed.write(to: map.file, atomically: true, encoding: .utf8)
        map = try load()
        map.values["move_up"] = "W"
        map.values["move_left"] = "A"
        try map.save()
        let edited = try load()
        precondition(edited.original == "move_up = T\r\nmove_up = W\nmove_down = K\r\n; keep\nmove_left = A\nmouse_speed = 2")
        precondition(edited.values["move_up"] == "W" && edited.values["move_down"] == "K")
        print("Binding editor tests passed")
    }
}
