pragma Singleton
import QtQuick
import Qt.labs.folderlistmodel
import Quickshell
import Quickshell.Io

QtObject {
    id: language
    property string preference: Quickshell.env("NIRI_SHELL_LANGUAGE") || "auto"
    readonly property string locale: normalize(preference === "auto" ? Qt.locale().name : preference)
    readonly property string base: locale.split("-")[0]
    readonly property var dateLocale: Qt.locale(locale.replace(/-/g, "_"))

    function normalize(tag) { return tag.trim().replace(/_/g, "-").toLowerCase() }
    function parse(file) {
        try {
            return JSON.parse(file.text())
        } catch (error) {
            console.warn("Invalid translation catalog", file.path, error)
            return {}
        }
    }

    // Always have a fallback, even before the directory model is ready.
    readonly property FileView english: FileView {
        path: Quickshell.shellPath("locales/en.json")
        blockLoading: true
    }
    readonly property FolderListModel files: FolderListModel {
        folder: Qt.resolvedUrl("locales/")
        nameFilters: ["*.json"]
        showDirs: false
    }
    readonly property Instantiator readers: Instantiator {
        model: language.files
        delegate: FileView {
            required property string fileName
            required property string filePath
            readonly property string tag: language.normalize(fileName.slice(0, -5))
            path: filePath
            blockLoading: true
            readonly property var messages: language.parse(this)
        }
    }
    readonly property var catalogs: {
        const result = { en: parse(english) }
        for (let i = 0; i < readers.count; ++i) {
            const file = readers.objectAt(i)
            if (file && file.tag !== "en") result[file.tag] = file.messages
        }
        return result
    }

    function textFor(section, key) {
        for (const tag of [locale, base, "en"]) {
            const value = catalogs[tag]?.[section]?.[key]
            if (typeof value === "string" && value.length) return value
        }
        return section + "." + key
    }

    function resolve(messages, key) {
        for (const tag of [locale, base, "en"]) {
            const value = messages[tag]?.[key] ?? catalogs[tag]?.shared?.[key]
            if (typeof value === "string" && value.length) return value
        }
        return ""
    }
}
