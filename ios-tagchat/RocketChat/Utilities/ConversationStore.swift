//
//  ConversationStore.swift
//  RocketChat
//

import Foundation
import SwiftData

/// Finds or creates the local (cached) conversation that mirrors a Supabase room.
enum ConversationStore {
    /// Look up a conversation by its shared room key, creating one when absent.
    static func conversation(
        forRoomKey roomKey: String,
        title: String,
        kind: TagKind,
        myHandle: String,
        ttl: ConversationTTL,
        context: ModelContext,
        scope: ChatScope = .general
    ) -> Conversation {
        let descriptor = FetchDescriptor<Conversation>(
            predicate: #Predicate { $0.roomKey == roomKey }
        )

        if let existing = try? context.fetch(descriptor).first {
            existing.title = title
            // A thread can only ever belong to one side, but an older cache row
            // predates the split — repair it in place rather than duplicating.
            existing.scopeRaw = scope.rawValue
            return existing
        }

        let conversation = Conversation(
            title: title,
            kind: kind,
            myHandle: myHandle,
            ttl: ttl,
            roomKey: roomKey,
            scope: scope
        )
        context.insert(conversation)
        return conversation
    }

    /// Remove the local mirror of a room, e.g. once a request is ignored.
    static func delete(roomKey: String, context: ModelContext) {
        let descriptor = FetchDescriptor<Conversation>(
            predicate: #Predicate { $0.roomKey == roomKey }
        )
        guard let existing = try? context.fetch(descriptor) else { return }
        for conversation in existing {
            context.delete(conversation)
        }
    }
}
