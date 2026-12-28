import Dependencies
import DependenciesTestSupport
import Foundation
import RBKit
import Testing

struct SecureEventInputClientTests {
  @Test
  func `events yields isEnabled on each clock tick and stops on cancellation`() async {
    let clock = TestClock()
    let values = LockIsolated([false, true, false])
    let client = SecureEventInputClient(
      isEnabled: {
        values.withValue { list in
          list.isEmpty ? false : list.removeFirst()
        }
      }
    )

    let received = LockIsolated([Bool]())
    let streamTask = Task {
      await withDependencies {
        $0.continuousClock = clock
      } operation: {
        for await value in client.events(interval: 1) {
          received.withValue { $0.append(value) }
          if received.value.count == 3 {
            break
          }
        }
      }
    }

    await clock.advance(by: .seconds(1))
    await clock.advance(by: .seconds(1))
    await clock.advance(by: .seconds(1))
    await streamTask.value

    #expect(received.value == [false, true, false])
  }
}
