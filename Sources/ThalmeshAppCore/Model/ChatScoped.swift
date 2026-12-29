/// Something that belongs to one chat: a question or a permission request.
public protocol ChatScoped {
    var chat: ChatID { get }
}

extension Question: ChatScoped {}

extension PermissionRequest: ChatScoped {}
