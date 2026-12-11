import Foundation
import CoreData

final class CoreDataStack {
    static let shared = CoreDataStack()

    let persistentContainer: NSPersistentContainer

    var context: NSManagedObjectContext {
        return persistentContainer.viewContext
    }

    private init() {
        // 1. Definir el modelo programático
        let model = NSManagedObjectModel()

        let entity = NSEntityDescription()
        entity.name = "SesionUsuario"
        entity.managedObjectClassName = NSStringFromClass(NSManagedObject.self)

        // 2. Definir atributos
        let attrId = NSAttributeDescription()
        attrId.name = "usuarioId"
        attrId.attributeType = .integer64AttributeType
        attrId.isOptional = false

        let attrToken = NSAttributeDescription()
        attrToken.name = "token"
        attrToken.attributeType = .stringAttributeType
        attrToken.isOptional = false

        let attrNombre = NSAttributeDescription()
        attrNombre.name = "nombreCompleto"
        attrNombre.attributeType = .stringAttributeType
        attrNombre.isOptional = false

        let attrCorreo = NSAttributeDescription()
        attrCorreo.name = "correo"
        attrCorreo.attributeType = .stringAttributeType
        attrCorreo.isOptional = false

        let attrRol = NSAttributeDescription()
        attrRol.name = "rol"
        attrRol.attributeType = .stringAttributeType
        attrRol.isOptional = false

        let attrDistrito = NSAttributeDescription()
        attrDistrito.name = "distrito"
        attrDistrito.attributeType = .stringAttributeType
        attrDistrito.isOptional = true

        let attrTelefono = NSAttributeDescription()
        attrTelefono.name = "telefono"
        attrTelefono.attributeType = .stringAttributeType
        attrTelefono.isOptional = true

        // Para usuarios "admin", guarda si están viendo la app como "dueno" o "cuidador"
        let attrVistaActiva = NSAttributeDescription()
        attrVistaActiva.name = "vistaActiva"
        attrVistaActiva.attributeType = .stringAttributeType
        attrVistaActiva.isOptional = false

        entity.properties = [
            attrId, attrToken, attrNombre, attrCorreo,
            attrRol, attrDistrito, attrTelefono, attrVistaActiva
        ]
        // --- Segunda entidad: MetodoPagoGuardado ---
        let pagoEntity = NSEntityDescription()
        pagoEntity.name = "MetodoPagoGuardado"
        pagoEntity.managedObjectClassName = NSStringFromClass(NSManagedObject.self)

        let pagoUsuarioId = NSAttributeDescription()
        pagoUsuarioId.name = "usuarioId"
        pagoUsuarioId.attributeType = .integer64AttributeType
        pagoUsuarioId.isOptional = false

        let pagoTipo = NSAttributeDescription()
        pagoTipo.name = "tipoMetodo" // "tarjeta" o "billetera"
        pagoTipo.attributeType = .stringAttributeType
        pagoTipo.isOptional = false

        let pagoEtiqueta = NSAttributeDescription()
        pagoEtiqueta.name = "etiquetaMostrar" // Ej: "Visa •••• 4242" o "Yape • 999888777"
        pagoEtiqueta.attributeType = .stringAttributeType
        pagoEtiqueta.isOptional = false

        let pagoTitular = NSAttributeDescription()
        pagoTitular.name = "titular"
        pagoTitular.attributeType = .stringAttributeType
        pagoTitular.isOptional = false
        pagoEntity.properties = [pagoUsuarioId, pagoTipo, pagoEtiqueta, pagoTitular]
        // Registrar ambas entidades en el modelo programático
        model.entities = [entity, pagoEntity]

        // 3. Inicializar contenedor SQLite
        persistentContainer = NSPersistentContainer(name: "CuidaPataDB", managedObjectModel: model)
        persistentContainer.loadPersistentStores { _, error in
            if let error = error {
                fatalError("Error cargando Core Data programático: \(error)")
            }
        }
        
    }

    // MARK: - Métodos de Gestión de Sesión

    func guardarSesion(token: String, usuario: Usuario, vistaInicial: RolUsuario? = nil) {
        cerrarSesion() // Garantizar una sola sesión activa

        guard let entity = NSEntityDescription.entity(forEntityName: "SesionUsuario", in: context) else { return }
        let sesion = NSManagedObject(entity: entity, insertInto: context)

        let vista: RolUsuario
        if let vistaInicial = vistaInicial, usuario.rol == .admin {
            vista = vistaInicial
        } else if usuario.rol == .admin {
            vista = .dueno
        } else {
            vista = usuario.rol
        }

        sesion.setValue(Int64(usuario.id), forKey: "usuarioId")
        sesion.setValue(token, forKey: "token")
        sesion.setValue(usuario.nombreCompleto, forKey: "nombreCompleto")
        sesion.setValue(usuario.correo, forKey: "correo")
        sesion.setValue(usuario.rol.rawValue, forKey: "rol")
        sesion.setValue(usuario.distrito ?? "", forKey: "distrito")
        sesion.setValue(usuario.telefono ?? "", forKey: "telefono")
        sesion.setValue(vista.rawValue, forKey: "vistaActiva")

        guardarContexto()
    }

    func obtenerSesionActual() -> (token: String, usuario: Usuario, vistaActiva: RolUsuario)? {
        let request = NSFetchRequest<NSManagedObject>(entityName: "SesionUsuario")
        request.fetchLimit = 1

        guard let resultados = try? context.fetch(request),
              let obj = resultados.first,
              let token = obj.value(forKey: "token") as? String,
              let nombre = obj.value(forKey: "nombreCompleto") as? String,
              let correo = obj.value(forKey: "correo") as? String,
              let rolStr = obj.value(forKey: "rol") as? String,
              let rol = RolUsuario(rawValue: rolStr),
              let vistaStr = obj.value(forKey: "vistaActiva") as? String,
              let vistaActiva = RolUsuario(rawValue: vistaStr) else {
            return nil
        }

        let id = Int(obj.value(forKey: "usuarioId") as? Int64 ?? 0)
        let distrito = obj.value(forKey: "distrito") as? String
        let telefono = obj.value(forKey: "telefono") as? String

        let usuario = Usuario(
            id: id,
            nombreCompleto: nombre,
            correo: correo,
            telefono: telefono,
            distrito: distrito,
            rol: rol,
            firebaseUid: nil,
            estaActivo: true
        )

        return (token, usuario, vistaActiva)
    }

    func actualizarVistaActiva(_ nuevaVista: RolUsuario) {
        let request = NSFetchRequest<NSManagedObject>(entityName: "SesionUsuario")
        request.fetchLimit = 1

        if let obj = try? context.fetch(request).first {
            obj.setValue(nuevaVista.rawValue, forKey: "vistaActiva")
            guardarContexto()
        }
    }

    func cerrarSesion() {
        let request = NSFetchRequest<NSManagedObject>(entityName: "SesionUsuario")
        if let resultados = try? context.fetch(request) {
            for obj in resultados {
                context.delete(obj)
            }
            guardarContexto()
        }
    }
    // MARK: - Gestión de Método de Pago Guardado
    struct InfoMetodoPago {
        let tipoMetodo: String      // "tarjeta" o "billetera"
        let etiquetaMostrar: String // "Visa •••• 4242" o "Yape • 999888777"
        let titular: String
    }

    func guardarMetodoPago(usuarioId: Int, tipoMetodo: String, etiquetaMostrar: String, titular: String) {
        eliminarMetodoPago(usuarioId: usuarioId)

        guard let entity = NSEntityDescription.entity(forEntityName: "MetodoPagoGuardado", in: context) else { return }
        let registro = NSManagedObject(entity: entity, insertInto: context)

        registro.setValue(Int64(usuarioId), forKey: "usuarioId")
        registro.setValue(tipoMetodo, forKey: "tipoMetodo")
        registro.setValue(etiquetaMostrar, forKey: "etiquetaMostrar")
        registro.setValue(titular, forKey: "titular")

        guardarContexto()
    }

    func obtenerMetodoPagoGuardado(usuarioId: Int) -> InfoMetodoPago? {
        let request = NSFetchRequest<NSManagedObject>(entityName: "MetodoPagoGuardado")
        request.predicate = NSPredicate(format: "usuarioId == %d", Int64(usuarioId))
        request.fetchLimit = 1

        guard let obj = try? context.fetch(request).first,
              let tipo = obj.value(forKey: "tipoMetodo") as? String,
              let etiqueta = obj.value(forKey: "etiquetaMostrar") as? String,
              let titular = obj.value(forKey: "titular") as? String else {
            return nil
        }

        return InfoMetodoPago(tipoMetodo: tipo, etiquetaMostrar: etiqueta, titular: titular)
    }

    func eliminarMetodoPago(usuarioId: Int) {
        let request = NSFetchRequest<NSManagedObject>(entityName: "MetodoPagoGuardado")
        request.predicate = NSPredicate(format: "usuarioId == %d", Int64(usuarioId))

        if let resultados = try? context.fetch(request) {
            for obj in resultados {
                context.delete(obj)
            }
            guardarContexto()
        }
    }

    
    private func guardarContexto() {
        if context.hasChanges {
            try? context.save()
        }
    }
}
