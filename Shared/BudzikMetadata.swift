import AlarmKit
import Foundation

/// Metadane przekazywane do Live Activity (widget extension).
/// Ten plik jest kompilowany zarówno do aplikacji, jak i do widget extension,
/// żeby obie strony widziały dokładnie ten sam typ.
struct BudzikMetadata: AlarmMetadata {
    var label: String
}
