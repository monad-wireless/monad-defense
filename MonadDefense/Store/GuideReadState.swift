import Foundation
import Observation

/// Which guide steps the reader has opened. Kept in `UserDefaults`, not
/// SwiftData: it is a reading position, not study progress, and it must never
/// touch the FSRS queue or the review logs that the Progress tab reports.
@MainActor
@Observable
final class GuideReadState {
    private static let key = "guide.read.v1"
    private static let savedKey = "guide.bookmarks.v1"
    private(set) var read: Set<String>
    private(set) var bookmarks: Set<String>

    init() {
        read = Set(UserDefaults.standard.stringArray(forKey: Self.key) ?? [])
        bookmarks = Set(UserDefaults.standard.stringArray(forKey: Self.savedKey) ?? [])
    }

    func toggleBookmark(_ id: String) {
        if !bookmarks.insert(id).inserted { bookmarks.remove(id) }
        persist(bookmarks, key: Self.savedKey)
    }

    func markRead(_ stepID: String) {
        guard !read.contains(stepID) else { return }
        read.insert(stepID)
        persist(read, key: Self.key)
    }

    private func persist(_ ids: Set<String>, key: String) {
        UserDefaults.standard.set(ids.sorted(), forKey: key)
    }

    func readCount(_ steps: [GuideStep]) -> Int {
        steps.filter { read.contains($0.id) }.count
    }

    func reset() {
        read = []
        UserDefaults.standard.removeObject(forKey: Self.key)
    }
}

/// A place in the course: a lesson and the step to open it at.
struct LessonRoute: Hashable {
    let lessonID: String
    var start = 0
}

/// The course and where the reader is in it, shared by the Today screen and
/// the Course tab. It also carries a request to open a lesson, so "Continue
/// the course" on Today can switch tabs and land on the right step.
@MainActor
@Observable
final class CourseStore {
    let guide: ThesisGuide?
    let readState = GuideReadState()
    /// Set by another screen; the Course tab opens it and clears it.
    var request: LessonRoute?

    init() {
        guide = ThesisGuide.loadBundled()
    }

    var stepsRead: Int {
        guard let guide else { return 0 }
        return readState.readCount(guide.thesisLessons.flatMap(\.steps))
    }

    var progress: Double {
        guard let guide, guide.stepCount > 0 else { return 0 }
        return Double(stepsRead) / Double(guide.stepCount)
    }

    /// The first step not yet read, in course order.
    var nextUnread: (lesson: GuideLesson, index: Int)? {
        firstUnread(in: guide?.thesisLessons ?? [])
    }

    func firstUnread(in lessons: [GuideLesson]) -> (lesson: GuideLesson, index: Int)? {
        lessons.firstStep { !readState.read.contains($0.id) }
    }

    func lesson(_ id: String) -> GuideLesson? {
        guide?.lessons.first { $0.id == id }
    }

    /// The lesson after `lesson` in course order.
    func lesson(after lesson: GuideLesson) -> GuideLesson? {
        guard let guide else { return nil }
        let lessons = guide.module(of: lesson)?.isFoundations == true
            ? guide.foundations?.lessons ?? [] : guide.thesisLessons
        guard let i = lessons.firstIndex(of: lesson), i + 1 < lessons.count else { return nil }
        return lessons[i + 1]
    }
}
