import EventKit
import EventKitUI
import SwiftUI

struct SelectedEvent: Identifiable {
    let id: String
    let event: EKEvent
}

/// Apple's own page for a calendar event, with editing when the calendar allows it.
struct EventDetailView: UIViewControllerRepresentable {
    let event: EKEvent
    @Environment(\.dismiss) private var dismiss

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIViewController(context: Context) -> UINavigationController {
        let controller = EKEventViewController()
        controller.event = event
        controller.allowsEditing = true
        controller.allowsCalendarPreview = true
        controller.delegate = context.coordinator
        return UINavigationController(rootViewController: controller)
    }

    func updateUIViewController(_ controller: UINavigationController, context: Context) {
        context.coordinator.onComplete = { dismiss() }
    }

    final class Coordinator: NSObject, EKEventViewDelegate {
        var onComplete: () -> Void = {}

        func eventViewController(
            _ controller: EKEventViewController,
            didCompleteWith action: EKEventViewAction
        ) {
            onComplete()
        }
    }
}
