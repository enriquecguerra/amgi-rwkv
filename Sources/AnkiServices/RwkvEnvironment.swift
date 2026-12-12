//
//  RwkvEnvironment.swift
//  AnkiServices
//
//  Where RWKV scheduling (the FSRS7/RWKV Anki fork) finds its model and keeps
//  its state. Shared by every service that asks the bridge for RWKV scores.
//

package import AnkiBackend
import Foundation

public enum RwkvEnvironment {
    /// The bundled SM195th Curve checkpoint, the desktop's next-family Small
    /// two-head model. The bridge pairs it with SM197sio in the adjacent
    /// directory. Previews, tests, and watchOS omit both.
    package static let modelPath: String? = Bundle.main.path(
        forResource: "weights.f32",
        ofType: "bin",
        inDirectory: "sm195th"
    )

    /// Start the Build 118 environment at the desktop's effective precision.
    /// Build 25 can still read its original rwkvSmallStatePrecision preference.
    public static let precisionKey = "rwkvBuild118StatePrecision"
    public static let defaultPrecision = "compact_lowrank"

    /// Match the valid precision choices accepted by the desktop profile.
    public static func effectivePrecision(_ stored: String?) -> String {
        switch stored {
        case "int8": "int8"
        case "f32": "f32"
        case "compact_cards_int4": "compact_cards_int4"
        default: defaultPrecision
        }
    }

    package static var precision: String {
        effectivePrecision(UserDefaults.standard.string(forKey: precisionKey))
    }

    /// The persisted model state lives beside the collection it describes.
    package static func cacheDir(_ backend: AnkiBackend) -> String? {
        backend.currentCollectionPath.map {
            URL(fileURLWithPath: $0)
                .deletingLastPathComponent()
                .appendingPathComponent("rwkv-state-cache-build118", isDirectory: true)
                .path
        }
    }
}
