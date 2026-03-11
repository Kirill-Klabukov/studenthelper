import Foundation

protocol LectureRepository {
    func fetchLectures() async throws -> [Lecture]
    func saveLecture(_ lecture: Lecture) async throws
    func updateLecture(_ lecture: Lecture) async throws
    func deleteLecture(id: UUID) async throws
    func resolveAudioURL(for lecture: Lecture) async throws -> URL
}

actor LocalLectureRepository: LectureRepository {
    private let fileManager = FileManager.default
    private let storageURL: URL

    init(fileName: String = "lectures.json") {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        storageURL = docs.appendingPathComponent(fileName)
    }

    func fetchLectures() async throws -> [Lecture] {
        guard fileManager.fileExists(atPath: storageURL.path) else {
            return []
        }

        let data = try Data(contentsOf: storageURL)
        return try JSONDecoder().decode([Lecture].self, from: data)
    }

    func saveLecture(_ lecture: Lecture) async throws {
        var all = try await fetchLectures()
        all.insert(lecture, at: 0)
        try persist(all)
    }

    func updateLecture(_ lecture: Lecture) async throws {
        var all = try await fetchLectures()
        guard let index = all.firstIndex(where: { $0.id == lecture.id }) else {
            all.insert(lecture, at: 0)
            try persist(all)
            return
        }

        all[index] = lecture
        try persist(all)
    }

    func deleteLecture(id: UUID) async throws {
        let all = try await fetchLectures()
        guard let lecture = all.first(where: { $0.id == id }) else {
            return
        }

        let filtered = all.filter { $0.id != id }
        try persist(filtered)

        let audioURL = try await resolveAudioURL(for: lecture)
        if fileManager.fileExists(atPath: audioURL.path) {
            try? fileManager.removeItem(at: audioURL)
        }
    }

    func resolveAudioURL(for lecture: Lecture) async throws -> URL {
        let docs = fileManager.urls(for: .documentDirectory, in: .userDomainMask).first!
        return docs.appendingPathComponent(lecture.audioFileName).appendingPathExtension("caf")
    }

    private func persist(_ lectures: [Lecture]) throws {
        let data = try JSONEncoder().encode(lectures)
        try data.write(to: storageURL, options: .atomic)
    }
}
