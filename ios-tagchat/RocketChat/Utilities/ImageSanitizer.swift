//
//  ImageSanitizer.swift
//  RocketChat
//
//  Re-encodes picked photos so nothing but pixels leaves the device.
//

import Foundation
import CoreGraphics
import ImageIO
import UniformTypeIdentifiers

/// Strips metadata from user-picked images before upload.
///
/// A photo of a found wallet taken at the finder's kitchen table carries GPS
/// coordinates in its EXIF block. Since lost & found photos are visible to every
/// signed-in user, uploading the original file would quietly leak a home
/// address. Re-encoding from the decoded bitmap drops EXIF, GPS, TIFF and IPTC
/// wholesale rather than trying to blank individual keys.
nonisolated enum ImageSanitizer {
    /// Longest edge kept, in pixels. Plenty to identify an object, small enough
    /// to upload on a phone connection.
    static let maxDimension: CGFloat = 1_600

    static let compressionQuality: CGFloat = 0.82

    /// Decode `data`, honour its orientation, and re-encode as a bare JPEG.
    /// Returns nil when the data isn't a decodable image.
    static func sanitizedJPEG(from data: Data) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else {
            return nil
        }

        // Building a "thumbnail" from the full image bakes in the orientation
        // transform and hands back a plain CGImage with no metadata attached.
        let decodeOptions: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxDimension,
            kCGImageSourceShouldCacheImmediately: true,
        ]

        guard let image = CGImageSourceCreateThumbnailAtIndex(
            source,
            0,
            decodeOptions as CFDictionary
        ) else {
            return nil
        }

        let output = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(
            output,
            UTType.jpeg.identifier as CFString,
            1,
            nil
        ) else {
            return nil
        }

        // Only the compression hint goes in — no metadata dictionaries.
        let encodeOptions: [CFString: Any] = [
            kCGImageDestinationLossyCompressionQuality: compressionQuality
        ]
        CGImageDestinationAddImage(destination, image, encodeOptions as CFDictionary)

        guard CGImageDestinationFinalize(destination) else { return nil }
        return output as Data
    }

    /// Whether image data still carries location metadata. Used to verify the
    /// sanitiser actually did its job before an upload leaves the device.
    static func containsLocationMetadata(in data: Data) -> Bool {
        guard
            let source = CGImageSourceCreateWithData(data as CFData, nil),
            let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil)
                as? [CFString: Any]
        else {
            return false
        }
        return properties[kCGImagePropertyGPSDictionary] != nil
    }
}
