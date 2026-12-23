// Copyright Justin Bishop, 2026

import CoreTransferable
import PantryDatesKit
import UniformTypeIdentifiers

// The database as a file to share, which is copied only once the person picks where it goes.
nonisolated struct DatabaseExport: Transferable {
  let services: Services

  static var transferRepresentation: some TransferRepresentation {
    FileRepresentation(exportedContentType: .database) { export in
      do {
        return SentTransferredFile(try export.services.database.export(to: .temporaryDirectory))
      } catch {
        export.services.reporter.report(.export, error)
        throw error
      }
    }
    .suggestedFileName("pantrydates.sqlite")
  }
}
