import Quickshell
import Quickshell.Io

Scope {
    id: keys
    required property string focused
    signal adjust(string output, int delta)

    IpcHandler {
        target: "brightness"
        function up(): void { keys.adjust(keys.focused, 5) }
        function down(): void { keys.adjust(keys.focused, -5) }
    }
}
