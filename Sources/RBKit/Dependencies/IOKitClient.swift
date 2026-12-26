import Dependencies
import DependenciesMacros
import Foundation
import IOKit

// MARK: - IOKitClient

@DependencyClient
public struct IOKitClient: Sendable {
  public var serviceMatching: @Sendable (_ name: UnsafePointer<CChar>?) -> CFMutableDictionary? = { _ in nil }
  public var serviceGetMatchingService: @Sendable (_ mainPort: mach_port_t, _ matching: CFDictionary?) -> io_service_t = { _, _ in
    0
  }

  public var objectRelease: @Sendable (_ object: io_object_t) -> kern_return_t = { _ in KERN_SUCCESS }
  public var registryEntryCreateCFProperty: @Sendable (
    _ entry: io_registry_entry_t,
    _ key: CFString,
    _ allocator: CFAllocator?,
    _ options: IOOptionBits,
  ) -> Unmanaged<CFTypeRef>? = { _, _, _, _ in nil }
}

extension IOKitClient {
  public static let liveValue = Self(
    serviceMatching: IOServiceMatching,
    serviceGetMatchingService: IOServiceGetMatchingService,
    objectRelease: IOObjectRelease,
    registryEntryCreateCFProperty: IORegistryEntryCreateCFProperty,
  )

}

extension DependencyValues {
  @DependencyEntry(liveValue: IOKitClient.liveValue)
  public var ioKitClient = IOKitClient()
}
