//
//  ChatModel.swift
//  ChatWithD
//
//  Created by Omprakash on 24/04/26.
//

import Foundation
import FirebaseFirestore
import FirebaseDatabase

struct Message {
    let id: String
    let senderId: String
    let senderEmail: String
    let text: String
    let timestamp: Double

    init(id: String = UUID().uuidString, senderId: String, senderEmail: String, text: String, timestamp: Double) {
        self.id = id
        self.senderId = senderId
        self.senderEmail = senderEmail
        self.text = text
        self.timestamp = timestamp
    }

    init(id: String, dict: [String: Any]) {
        self.id = id
        self.senderId = dict["senderId"] as? String ?? ""
        self.senderEmail = dict["senderEmail"] as? String ?? ""
        self.text = dict["text"] as? String ?? ""
        self.timestamp = dict["timestamp"] as? Double ?? 0
    }

    var toDict: [String: Any] {
        return [
            "senderId": senderId,
            "senderEmail": senderEmail,
            "text": text,
            "timestamp": timestamp
        ]
    }
}


class ChatService {

    private let ref = Database.database().reference()
    private var messagesRef: DatabaseReference?
    private var isCurrentlyTyping = false

//    func listenMessages(chatId: String, completion: @escaping ([Message]) -> Void) {
//        messagesRef = ref.child("chats").child(chatId).child("messages")
//
//        messagesRef?.observe(.value, with: { snapshot in
//            var messages: [Message] = []
//
//            for child in snapshot.children {
//                if let snap = child as? DataSnapshot,
//                   let dict = snap.value as? [String: Any] {
//                    let msg = Message(id: snap.key, dict: dict)
//                    messages.append(msg)
//                }
//            }
//
//            messages.sort { $0.timestamp < $1.timestamp }
//            completion(messages)
//        })
//    }
    
    func setTyping(chatId: String, userId: String, isTyping: Bool) {
        guard isTyping != isCurrentlyTyping else { return }
        isCurrentlyTyping = isTyping

        let typingRef = ref
            .child("chats")
            .child(chatId)
            .child("typing")
            .child(userId)
        
        print("setTyping",typingRef)
        typingRef.setValue(isTyping)
        typingRef.onDisconnectRemoveValue()
    }
    
    func observeTyping(chatId: String, otherUserId: String, completion: @escaping (Bool) -> Void) {
        let typingRef = ref
            .child("chats")
            .child(chatId)
            .child("typing")
            .child(otherUserId)

        print("observeTyping",typingRef)
        typingRef.observe(.value) { snapshot in
            let isTyping = snapshot.value as? Bool ?? false
            completion(isTyping)
        }
    }
    
    func listenMessages(chatId: String, onNewMessage: @escaping (Message) -> Void) {
        messagesRef = ref.child("chats").child(chatId).child("messages")

        messagesRef?.observe(.childAdded) { snapshot in
            if let dict = snapshot.value as? [String: Any] {
                let message = Message(id: snapshot.key, dict: dict)
                onNewMessage(message)
            }
        }
    }

    func sendMessage(chatId: String, text: String, senderId: String, senderEmail: String) {
        let msgRef = ref.child("chats").child(chatId).child("messages").childByAutoId()

        let message = Message(
            senderId: senderId,
            senderEmail: senderEmail,
            text: text,
            timestamp: Date().timeIntervalSince1970
        )

        msgRef.setValue(message.toDict)
    }

    func stopListening() {
        messagesRef?.removeAllObservers()
    }
}
