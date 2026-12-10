import CoreGraphics
import Foundation
import ImageIO
import SwiftUI

/// One function from a picture's subject to the file that shows it, with the
/// fallbacks of `ART-README.md` §3 rule 1 and the surface specs. A missing id
/// never draws a blank: the caller gets the category picture, and when even
/// that is absent a paper disc is drawn and the resolution says it is missing.
public enum ArtLoader {
    /// The path of an art id inside the `art/` folder, by the naming rule of
    /// `ART-README.md` §1: `ingredients/ing-<id>.png`, `categories/cat-<id>.png`,
    /// `dishes/dish-<id>.jpg`, `spots/spot-<id>.png`, `texture/<id>.jpg`,
    /// `scenes/scene-<id>.png`.
    public static func path(for id: ArtID) -> String? {
        switch id.group {
        case "ingredient": "ingredients/ing-\(id.name).png"
        case "category": "categories/cat-\(id.name).png"
        case "dish": "dishes/dish-\(id.name).jpg"
        case "spot": "spots/spot-\(id.name).png"
        case "texture": "texture/\(id.name).jpg"
        case "scene": "scenes/scene-\(id.name).png"
        default: nil
        }
    }

    /// The fallbacks of a subject, in order, after its own id.
    public static func fallbacks(of subject: ArtSubject) -> [ArtID] {
        switch subject {
        case let .ingredient(_, category), let .dish(_, category):
            [ArtID("category.\(category.rawValue)")]
        case let .scene(_, recipeArtId, category):
            [recipeArtId, category.map { ArtID("category.\($0.rawValue)") }].compactMap { $0 }
        case .category, .spot, .paperTexture, .customIngredient, .raw:
            []
        }
    }

    /// The `art/` folder of a bundle, where `project.yml` puts the folder
    /// reference of `assets/art`.
    public static func artRoot(in bundle: Bundle) -> URL? {
        bundle.resourceURL?.appending(path: "art", directoryHint: .isDirectory)
    }

    /// Resolves a subject against the art folder of a bundle.
    public static func resolve(_ subject: ArtSubject, in bundle: Bundle = .main) -> ArtResolution {
        resolve(subject, artRoot: artRoot(in: bundle))
    }

    /// Resolves a subject against an art folder on disk.
    public static func resolve(_ subject: ArtSubject, artRoot: URL?) -> ArtResolution {
        let requested = subject.requestedID
        if let path = path(for: requested), fileExists(path, at: artRoot) {
            return ArtResolution(requested: requested, used: requested, path: path, isFallback: false)
        }
        for fallback in fallbacks(of: subject) {
            if let path = path(for: fallback), fileExists(path, at: artRoot) {
                return ArtResolution(requested: requested, used: fallback, path: path, isFallback: true)
            }
        }
        return ArtResolution(requested: requested, used: nil, path: nil, isFallback: false)
    }

    /// The URL of a resolution under an art folder, or nil.
    public static func url(of resolution: ArtResolution, artRoot: URL?) -> URL? {
        guard let path = resolution.path, let artRoot else { return nil }
        return artRoot.appending(path: path)
    }

    /// The URL of a resolution in a bundle, or nil.
    public static func url(of resolution: ArtResolution, in bundle: Bundle = .main) -> URL? {
        url(of: resolution, artRoot: artRoot(in: bundle))
    }

    /// Whether a relative path exists under an art folder.
    public static func fileExists(_ path: String, at artRoot: URL?) -> Bool {
        guard let artRoot else { return false }
        return FileManager.default.fileExists(atPath: artRoot.appending(path: path).path(percentEncoded: false))
    }

    /// The picture of a subject, or nil when nothing was found.
    public static func image(for subject: ArtSubject, in bundle: Bundle = .main) -> Image? {
        let resolution = resolve(subject, in: bundle)
        guard let url = url(of: resolution, in: bundle) else { return nil }
        return image(at: url)
    }

    /// Loads one picture file at its 3x scale (`ART-README.md` §3 rule 4).
    public static func image(at url: URL) -> Image? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil),
              let picture = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            return nil
        }
        return Image(decorative: picture, scale: 3)
    }
}

/// The maximum display sizes of `ART-README.md` §3 rule 3, in points.
public enum FSArtDisplay: Sendable {
    public static let dishMaxWidth: CGFloat = 320
    public static let cutoutMax: CGFloat = 120
    public static let spotMax: CGFloat = 240
    public static let noRecipesSpotMax: CGFloat = 218
    public static let bellSpotMax: CGFloat = 110
}
