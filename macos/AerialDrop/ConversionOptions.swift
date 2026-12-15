import CoreGraphics
import Foundation

/// Per-import conversion choices. All values are clamped downstream; the
/// hard-won encoding invariants (HEVC Main10, 30 fps, temporal sub-layers,
/// closed GOP) are fixed and are NOT part of this type.
struct ConversionOptions: Sendable, Equatable {
    enum Quality: String, Sendable, Equatable {
        case standard
        case high
        case maximum
    }

    /// Horizontal position of the visible 16:9 window in source space:
    /// 0 = left edge, 0.5 = center (today's behavior), 1 = right edge.
    var cropOffset: Double = 0.5
    /// Desired output height cap in points/pixels; nil = no user cap
    /// (the pipeline's existing absolute 4K cap still applies).
    var outputHeightCap: Int? = nil
    var quality: Quality = .standard
}

/// Horizontal pan applied on top of the centered crop-to-fill transform.
/// For sources wider than the render aspect, the visible window can slide by
/// ±excess/2, where excess is the over-wide source width after scaling.
/// Non-wide sources (no horizontal excess) always return 0.
func cropPan(cropOffset: Double, sourceSize: CGSize, renderSize: CGSize) -> CGFloat {
    guard cropOffset.isFinite else { return 0 }
    let scale = max(renderSize.width / sourceSize.width, renderSize.height / sourceSize.height)
    let excess = sourceSize.width * scale - renderSize.width
    guard excess > 0 else { return 0 }
    let fraction = min(max(cropOffset, 0), 1) - 0.5
    return CGFloat(fraction) * excess
}

/// Effective output height: the user's cap (if any), never above the source
/// height and never above the existing absolute 4K cap when no cap is set,
/// and never below 2.
func clampedOutputHeight(_ requested: Int?, sourceHeight: Int) -> Int {
    max(2, min(sourceHeight, requested ?? 2160))
}

/// Exact even-sized 16:9 output frame used by the native HEVC encoder. This
/// keeps preview metadata and the encoder on the same no-upscale, 4K-capped
/// contract for wide, portrait, and standard landscape sources.
func encodedOutputSize(sourceSize: CGSize, outputHeightCap: Int?) -> CGSize {
    guard sourceSize.width.isFinite, sourceSize.height.isFinite,
          sourceSize.width > 0, sourceSize.height > 0 else {
        return CGSize(width: 2, height: 2)
    }

    let maxHeight = clampedOutputHeight(outputHeightCap, sourceHeight: Int(sourceSize.height))
    let target: CGSize
    if sourceSize.width / sourceSize.height >= 16.0 / 9.0 {
        let height = min(sourceSize.height, CGFloat(maxHeight))
        target = CGSize(width: height * (16.0 / 9.0), height: height)
    } else {
        let width = min(sourceSize.width, CGFloat(maxHeight) * (16.0 / 9.0))
        target = CGSize(width: width, height: width * (9.0 / 16.0))
    }
    return CGSize(
        width: max(2, floor(target.width / 2) * 2),
        height: max(2, floor(target.height / 2) * 2)
    )
}

/// Output bitrate for a quality preset, bucketed by rendered height.
/// Buckets: ≥1600 → 2160p row, 1200–1599 → 1440p row, <1200 → 1080p row.
func bitrateBps(quality: ConversionOptions.Quality, renderHeight: Int) -> Int {
    let standard: Int
    let high: Int
    let maximum: Int
    switch renderHeight {
    case 1600...:
        (standard, high, maximum) = (20_000_000, 32_000_000, 48_000_000)
    case 1200..<1600:
        (standard, high, maximum) = (12_000_000, 18_000_000, 28_000_000)
    default:
        (standard, high, maximum) = (8_000_000, 12_000_000, 18_000_000)
    }
    switch quality {
    case .standard: return standard
    case .high: return high
    case .maximum: return maximum
    }
}

/// Estimated encoded bytes for the fixed 80-second native Aerial loop. The
/// estimate intentionally uses the same bitrate bucket as the encoder; the
/// container's short-lived overhead is covered by the working-space reserve.
func estimatedAerialOutputBytes(
    sourceSize: CGSize,
    options: ConversionOptions
) -> Int64 {
    let outputSize = encodedOutputSize(
        sourceSize: sourceSize,
        outputHeightCap: options.outputHeightCap
    )
    let bitsPerSecond = Int64(
        bitrateBps(
            quality: options.quality,
            renderHeight: Int(outputSize.height)
        )
    )
    return bitsPerSecond * 80 / 8
}

/// Peak free space required before encoding begins. Short sources briefly
/// keep both the encoded segment and its repeated final movie, so reserve two
/// output-sized files plus 128 MiB for container variance, thumbnails, and
/// catalogue backups.
func requiredImportStorageBytes(
    sourceSize: CGSize,
    options: ConversionOptions
) -> Int64 {
    estimatedAerialOutputBytes(sourceSize: sourceSize, options: options) * 2
        + 128 * 1_024 * 1_024
}
