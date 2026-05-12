//
//  ChatViewController.swift
//  ChatWithD
//
//  Created by Omprakash on 25/04/26.
//

import UIKit
import FirebaseAuth

class ChatViewController: UIViewController {

    var chatId: String? = "general_chat"
    private var messages: [Message] = []
    private let chatService = ChatService()
    private var typingTimer: Timer?
    
    var currentUserId: String? = ""
    var otherUserId: String? = ""

  
    private let tableView: UITableView = {
        let tv = UITableView()
        tv.separatorStyle = .none
        tv.backgroundColor = .systemBackground
        tv.keyboardDismissMode = .interactive
        tv.translatesAutoresizingMaskIntoConstraints = false
        return tv
    }()

    private let inputContainerView: UIView = {
        let view = UIView()
        view.backgroundColor = .systemBackground
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private let inputTextField: UITextField = {
        let tf = UITextField()
        tf.placeholder = "Type a message..."
        tf.borderStyle = .roundedRect
        tf.backgroundColor = .systemGray6
        tf.translatesAutoresizingMaskIntoConstraints = false
        return tf
    }()
    private let typingLabel: UILabel = {
        let label = UILabel()
        label.text = "Typing..."
        label.font = UIFont.systemFont(ofSize: 12)
        label.textColor = .gray
        label.isHidden = true
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let sendButton: UIButton = {
        let button = UIButton(type: .system)
        button.setImage(UIImage(systemName: "paperplane.fill"), for: .normal)
        button.tintColor = .systemBlue
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private let logoutButton: UIBarButtonItem = {
        let button = UIBarButtonItem()
        button.title = "Logout"
        button.style = .plain
        return button
    }()

    private var inputContainerBottomConstraint: NSLayoutConstraint!

    override func viewDidLoad() {
        super.viewDidLoad()
        setupUI()
        setupKeyboardObservers()
        setupActions()
        observeTyping()
        loadMessages()
    }


    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        chatService.stopListening()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    private func setupUI() {
        view.backgroundColor = .systemBackground
        title = "Chat"

        navigationItem.rightBarButtonItem = logoutButton
        navigationItem.hidesBackButton = true

        view.addSubview(tableView)
        view.addSubview(inputContainerView)
        inputContainerView.addSubview(inputTextField)
        inputContainerView.addSubview(sendButton)
        view.addSubview(typingLabel)

        let divider = UIView()
        divider.backgroundColor = .systemGray4
        divider.translatesAutoresizingMaskIntoConstraints = false
        inputContainerView.addSubview(divider)

        inputContainerBottomConstraint = inputContainerView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor)

        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: inputContainerView.topAnchor),

            inputContainerView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            inputContainerView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            inputContainerBottomConstraint,
            inputContainerView.heightAnchor.constraint(equalToConstant: 60),

            divider.topAnchor.constraint(equalTo: inputContainerView.topAnchor),
            divider.leadingAnchor.constraint(equalTo: inputContainerView.leadingAnchor),
            divider.trailingAnchor.constraint(equalTo: inputContainerView.trailingAnchor),
            divider.heightAnchor.constraint(equalToConstant: 0.5),

            inputTextField.leadingAnchor.constraint(equalTo: inputContainerView.leadingAnchor, constant: 16),
            inputTextField.centerYAnchor.constraint(equalTo: inputContainerView.centerYAnchor),
            inputTextField.trailingAnchor.constraint(equalTo: sendButton.leadingAnchor, constant: -8),
            inputTextField.heightAnchor.constraint(equalToConstant: 40),

           
            typingLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            typingLabel.bottomAnchor.constraint(equalTo: inputTextField.topAnchor, constant: -4),
          
            
            sendButton.trailingAnchor.constraint(equalTo: inputContainerView.trailingAnchor, constant: -16),
            sendButton.centerYAnchor.constraint(equalTo: inputContainerView.centerYAnchor),
            sendButton.widthAnchor.constraint(equalToConstant: 44),
            sendButton.heightAnchor.constraint(equalToConstant: 44)
        ])

        tableView.delegate = self
        tableView.dataSource = self
        tableView.register(MessageCell.self, forCellReuseIdentifier: MessageCell.identifier)
    }

    private func setupKeyboardObservers() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardWillShow),
            name: UIResponder.keyboardWillShowNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(keyboardWillHide),
            name: UIResponder.keyboardWillHideNotification,
            object: nil
        )
    }

    private func setupActions() {
        sendButton.addTarget(self, action: #selector(sendTapped), for: .touchUpInside)
        logoutButton.target = self
        logoutButton.action = #selector(logoutTapped)

        inputTextField.delegate = self

        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(dismissKeyboard))
        tapGesture.cancelsTouchesInView = false
        tableView.addGestureRecognizer(tapGesture)
    }

//    private func loadMessages() {
//        chatService.listenMessages(chatId: chatId) { [weak self] msgs in
//            self?.messages = msgs
//            DispatchQueue.main.async {
//                self?.tableView.reloadData()
//                self?.scrollToBottom(animated: false)
//            }
//        }
//    }
    
    private func observeTyping() {
        guard let chatId = chatId,
              let otherUserId = otherUserId else {
            print("❌ Missing data")
            return
        }

        chatService.observeTyping(chatId: chatId, otherUserId: otherUserId) { [weak self] isTyping in
            DispatchQueue.main.async {
                self?.updateTypingUI(isTyping)
            }
        }
    }
    
    private func loadMessages() {
        print("chatId",chatId)
        chatService.listenMessages(chatId: chatId!) { [weak self] message in
            guard let self = self else { return }

            DispatchQueue.main.async {
                self.messages.append(message)

                let indexPath = IndexPath(row: self.messages.count - 1, section: 0)

                self.tableView.insertRows(at: [indexPath], with: .automatic)
                self.scrollToBottom(animated: true)
            }
        }
    }

    @objc private func sendTapped() {
        guard let text = inputTextField.text?.trimmingCharacters(in: .whitespacesAndNewlines),
              !text.isEmpty else { return }

        guard let userId = AuthService.shared.currentUserId,
              let userEmail = AuthService.shared.currentUser?.email else {
            showAlert(message: "You must be logged in to send messages")
            return
        }

        chatService.sendMessage(
            chatId: chatId!,
            text: text,
            senderId: userId,
            senderEmail: userEmail
        )

        inputTextField.text = ""
    }

    @objc private func logoutTapped() {
        do {
            try AuthService.shared.signOut()
            dismiss(animated: true)
        } catch {
            showAlert(message: "Failed to logout: \(error.localizedDescription)")
        }
    }

    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }

    @objc private func keyboardWillShow(_ notification: Notification) {
        guard let keyboardFrame = notification.userInfo?[UIResponder.keyboardFrameEndUserInfoKey] as? CGRect,
              let duration = notification.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double else {
            return
        }

        let keyboardHeight = keyboardFrame.height - view.safeAreaInsets.bottom

        UIView.animate(withDuration: duration) {
            self.inputContainerBottomConstraint.constant = -keyboardHeight
            self.view.layoutIfNeeded()
        }

        scrollToBottom(animated: true)
    }

    @objc private func keyboardWillHide(_ notification: Notification) {
        guard let duration = notification.userInfo?[UIResponder.keyboardAnimationDurationUserInfoKey] as? Double else {
            return
        }

        UIView.animate(withDuration: duration) {
            self.inputContainerBottomConstraint.constant = 0
            self.view.layoutIfNeeded()
        }
    }

    private func scrollToBottom(animated: Bool) {
        guard !messages.isEmpty else { return }
        let indexPath = IndexPath(row: messages.count - 1, section: 0)
        tableView.scrollToRow(at: indexPath, at: .bottom, animated: animated)
    }

    private func showAlert(message: String) {
        let alert = UIAlertController(title: nil, message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}

extension ChatViewController: UITableViewDelegate, UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return messages.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(withIdentifier: MessageCell.identifier, for: indexPath) as? MessageCell else {
            return UITableViewCell()
        }

        let message = messages[indexPath.row]
        let isFromCurrentUser = message.senderId == AuthService.shared.currentUserId
        cell.configure(with: message, isFromCurrentUser: isFromCurrentUser)

        return cell
    }
}

extension ChatViewController: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        sendTapped()
        return true
    }
    
    func textViewDidChange(_ textView: UITextView) {
        chatService.setTyping(chatId: chatId ?? "", userId: currentUserId ?? "", isTyping: true)
        debounceStopTyping()
    }
    
    private func debounceStopTyping() {
        typingTimer?.invalidate()

        typingTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: false) { [weak self] _ in
            self?.chatService.setTyping(chatId: self?.chatId ?? "",
                                        userId: self?.currentUserId ?? "",
                                        isTyping: false)
        }
    }
   
    
   
//    private func updateTypingUI(_ isTyping: Bool) {
//        self.title = isTyping ? "Typing..." : "Chat"
//    }
    
    private func updateTypingUI(_ isTyping: Bool) {
        typingLabel.isHidden = !isTyping
    }
}
