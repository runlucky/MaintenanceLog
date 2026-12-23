#if DEBUG
import CoreData
import SwiftData

extension RecordStore {
    /// iCloudの開発環境に、すべての型と属性を作る。使い方は docs/release.md
    static func createCloudKitSchema() throws {
        guard let model = NSManagedObjectModel.makeManagedObjectModel(for: entities) else { throw CocoaError(.featureUnsupported) }
        let description = NSPersistentStoreDescription(url: .temporaryDirectory.appending(path: "schema.store"))
        description.cloudKitContainerOptions = NSPersistentCloudKitContainerOptions(containerIdentifier: "iCloud.jp.kakeru.maintenancelog")
        description.shouldAddStoreAsynchronously = false
        let container = NSPersistentCloudKitContainer(name: "Schema", managedObjectModel: model)
        container.persistentStoreDescriptions = [description]
        var failure: (any Error)? = nil
        container.loadPersistentStores { failure = $1 }
        if let failure { throw failure }
        try container.initializeCloudKitSchema()
    }
}
#endif
