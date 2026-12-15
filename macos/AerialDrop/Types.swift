import Foundation

func isSupportedImportVideo(_ url: URL) -> Bool {
    ["mp4","m4v","mov"].contains(url.pathExtension.lowercased())
}

enum AerialDropError: Error {
    case unsupportedFile
    case noVideoTrack
    case exportSessionUnavailable
    case exportFailed(String)
    case thumbnailFailed
    case videoTooShort
    case incompatibleExportCodec
    case incompatibleSourceCodec
    case passthroughUnavailable
    case installedFileMissing(URL)
    case nativeVideoTooShort(Double)
    case nativeVideoDoesNotStartAtZero(Double)
    case nativeVideoWrongFrameRate(Float)
    case nativeVideoNotMain10(Int)
    case nativeVideoNotFullRange
    case main10EncodingUnavailable
}
