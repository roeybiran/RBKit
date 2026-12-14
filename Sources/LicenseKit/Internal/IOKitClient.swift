import Dependencies
import DependenciesMacros
import Foundation
import IOKit

// MARK: - IOKitClient

@DependencyClient
struct IOKitClient: Sendable {
  var serviceMatching: @Sendable (_ name: String) -> CFMutableDictionary? = { _ in nil }
  var serviceGetMatchingService: @Sendable (_ mainPort: mach_port_t, _ matching: CFDictionary?) -> io_service_t = { _, _ in
    0
  }

  var objectRelease: @Sendable (_ object: io_object_t) -> kern_return_t = { _ in KERN_SUCCESS }
  var registryEntryCreateCFProperty: @Sendable (
    _ entry: io_registry_entry_t,
    _ key: CFString,
    _ allocator: CFAllocator?,
    _ options: IOOptionBits,
  ) -> Unmanaged<CFTypeRef>? = { _, _, _, _ in nil }
}

// MARK: DependencyKey

extension IOKitClient: DependencyKey {
  static let liveValue = Self(
    serviceMatching: { IOServiceMatching($0) },
    serviceGetMatchingService: { IOServiceGetMatchingService($0, $1) },
    objectRelease: { IOObjectRelease($0) },
    registryEntryCreateCFProperty: { IORegistryEntryCreateCFProperty($0, $1, $2, $3) },
  )

  static let testValue = Self()
}

extension DependencyValues {
  var ioKitClient: IOKitClient {
    get { self[IOKitClient.self] }
    set { self[IOKitClient.self] = newValue }
  }
}
