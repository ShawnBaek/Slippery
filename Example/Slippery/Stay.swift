import Foundation

struct Stay: Identifiable {
  let id: String
  var imageName: String { id }
  let name: String
  let location: String
  let rating: String
  let nightlyRate: Int

  static let samples = [
    Stay(
      id: "canyon", name: "Desert hideaway", location: "Sedona, Arizona", rating: "4.95",
      nightlyRate: 285),
    Stay(
      id: "aegean", name: "Aegean cave house", location: "Oia, Greece", rating: "4.98",
      nightlyRate: 320),
    Stay(
      id: "fjord", name: "Fjord cabin", location: "Loen, Norway", rating: "4.99",
      nightlyRate: 245),
    Stay(
      id: "ubud", name: "Jungle pool villa", location: "Ubud, Bali", rating: "4.97",
      nightlyRate: 185),
    Stay(
      id: "cedar", name: "Cedar A-frame", location: "Hakuba, Japan", rating: "4.96",
      nightlyRate: 210),
  ]
}
