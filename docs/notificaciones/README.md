# Notificaciones en iOS

Avisos push con Firebase Cloud Messaging (FCM), enviados desde Supabase. La app comparte servidor, proyecto de Firebase y Edge Function con Android (repositorio Roomies).

**La regla:** para avisar a alguien basta con insertar una fila en `roomies.notifications`. El resto ocurre solo: aparece en su bandeja, llega a sus teléfonos y, al tocarla, abre la pantalla correcta.

```mermaid
flowchart LR
    N[(notifications)] -- "trigger + pg_net" --> F["Edge Function push"]
    F --> FCM[Firebase] --> APNs --> D[NotificationAppDelegate]
    D --> B[Banner]
    D --> C[Centro de notificaciones]
    D --> I[Bandeja y contador]
```

> **Estado:** los push reales aún no funcionan en iPhone. Falta la membresía de Apple Developer Program y la clave APNs. Los pasos están en la sección 1. En el simulador se puede probar todo lo que ocurre dentro de la app.

- [1. Configurar Apple y Firebase](#1-configurar-apple-y-firebase)
- [2. Actualizar la Edge Function](#2-actualizar-la-edge-function)
- [3. Probar](#3-probar)
- [4. Agregar un tipo de aviso](#4-agregar-un-tipo-de-aviso)
- [5. Cómo funciona en la app](#5-cómo-funciona-en-la-app)
- [6. Diferencias con Android](#6-diferencias-con-android)
- [7. Solución de problemas](#7-solución-de-problemas)

## 1. Configurar Apple y Firebase

### Lo que ya está hecho

- App iOS `com.ger.roomies` en Firebase, con su `GoogleService-Info.plist` en `TrustedRoomie/`. Ese archivo no es secreto.
- Paquete `firebase-ios-sdk` con `FirebaseMessaging`.
- Permiso de push (`TrustedRoomie.entitlements`), **solo para el simulador**: una cuenta gratuita no puede firmarlo, y así la app se sigue pudiendo instalar en un iPhone, sin push.

### Lo que falta

1. Inscríbete en [Apple Developer Program](https://developer.apple.com/programs/) (99 USD al año).
2. En [developer.apple.com](https://developer.apple.com/account) > **Certificates, Identifiers & Profiles > Identifiers**, comprueba que existe `com.ger.roomies` con **Push Notifications** activado. Xcode puede crearlo al firmar.
3. En **Keys**, pulsa **+**, ponle un nombre y marca **Apple Push Notifications service (APNs)**. Si pide el entorno, elige Sandbox y Production. Descarga el `.p8` (solo se puede una vez) y anota el **Key ID**.
4. En Firebase > **Configuración del proyecto > Cloud Messaging**, elige la app iOS y sube el `.p8` en **Clave de autenticación de APNs**, con el Key ID y tu Team ID.
5. Activa el permiso también para iPhone. En Xcode, target **TrustedRoomie > Build Settings > Code Signing Entitlements**, el valor está solo en la fila *Any iOS Simulator SDK*. Ponlo en Debug y Release, sin condición: `TrustedRoomie/TrustedRoomie.entitlements`. En `project.pbxproj` equivale a cambiar `"CODE_SIGN_ENTITLEMENTS[sdk=iphonesimulator*]"` por `CODE_SIGN_ENTITLEMENTS`.

> El `.p8` y la clave de la cuenta de servicio de Firebase permiten enviar avisos a todos tus usuarios. Guárdalos fuera del repositorio: nunca en la app ni en git.

El entorno `development` del archivo de permisos es correcto: Xcode lo cambia a `production` al distribuir.

Sin `GoogleService-Info.plist` la app funciona, pero no recibe push.

## 2. Actualizar la Edge Function

La función `supabase/functions/push/index.ts` del repositorio Roomies agrega para iOS la caducidad de 24 horas y la categoría que muestra el botón **Marcar como leída**. Hay que copiarla al servidor. Desde la raíz de Roomies, con tu usuario, servidor y ruta:

```bash
scp -r supabase/functions/push usuario@servidor:/ruta/docker/volumes/functions/
```

Y en el servidor, en la carpeta de `docker-compose.yml`:

```bash
docker compose restart functions
```

El SQL ya está aplicado y admite iOS. El resto de la configuración del servidor está en `docs/notificaciones/README.md` de Roomies.

## 3. Probar

### En el simulador

No pasa por Supabase ni por Firebase: entrega el aviso directamente a la app. Guarda esto como `aviso.apns`:

```json
{
  "Simulator Target Bundle": "com.ger.roomies",
  "aps": {
    "alert": { "title": "Pago por confirmar", "body": "Luz · $450.00" },
    "sound": "default",
    "category": "ROOMIES_NOTIFICATION"
  },
  "kind": "pay",
  "title": "Pago por confirmar",
  "subtitle": "Luz · $450.00",
  "target_screen": "payments",
  "target_params": "{}"
}
```

```bash
xcrun simctl push booted aviso.apns
```

Para probar la bandeja y la marca de leído, agrega `id` y `user_id` de una fila real de `notifications`. Si `user_id` no es el usuario en sesión, el aviso se descarta con la app abierta.

### En un iPhone

Necesita las secciones 1 y 2 completas.

1. Instala la app, acepta el permiso e inicia sesión.
2. Comprueba que el teléfono se registró:

   ```sql
   select user_id, platform, updated_at from roomies.device_tokens where platform = 'ios';
   ```

3. Envía un aviso:

   ```sql
   select roomies.notify_user(
       (select id from roomies.users where email = 'tu_cuenta@ejemplo.com'),
       'general', 'Hola', 'Las notificaciones funcionan');
   ```

4. Repite con la app abierta, en segundo plano y cerrada.
5. Revisa qué respondió la función:

   ```sql
   select status_code, content, error_msg, created
   from net._http_response order by created desc limit 5;
   ```

   Lo correcto es `200`, con `sent` igual al número de dispositivos.

## 4. Agregar un tipo de aviso

Ejemplo con `mascota`:

1. **Base de datos y Android:** sigue la sección "Agregar un tipo de aviso" de Roomies.
2. **`NotificationKindEnum.swift`:**

   ```swift
   case mascota = "mascota"
   ```

3. **`NotificationSpec.swift`.** El compilador falla hasta que lo agregues. El icono es una imagen de Assets:

   ```swift
   case .mascota:
       NotificationSpec(icon: "home_icon_svg", defaultTarget: .inbox)
   ```

Las versiones anteriores de la app lo muestran como general, también en la bandeja.

Para abrir una pantalla nueva, agrega el destino en `NotificationTarget.swift`.

## 5. Cómo funciona en la app

La lógica está en `TrustedRoomie/Notifications`:

| Archivo | Responsabilidad |
|---|---|
| `NotificationAppDelegate` | Recibe de Firebase e iOS y delega |
| `PushHandler` | Decide qué hacer con un aviso que llega con la app abierta |
| `PushMessage` | Modelo del aviso; comparte claves con la Edge Function |
| `NotificationSpec` | Icono y destino de cada tipo |
| `NotificationTarget` | Destinos permitidos y dónde están según el rol |
| `NotificationPresenter` | Botón de los avisos y retirarlos del Centro de notificaciones |
| `InAppNotifier` | Lleva los avisos al banner |
| `ActiveChat` | Conversación a la vista; sus mensajes no generan avisos |
| `NotificationRouter` | Guarda el aviso tocado hasta que se pueda navegar |
| `PushTokenManager` | Registra y elimina este dispositivo |
| `NotificationSessionSync` | Prepara todo al entrar y lo limpia al salir |

`NotificationHost` (`UI/Components/Notifications`) muestra el banner y navega. Los datos están en `Repositories/Notifications`.

### Usarlo desde un ViewModel

```swift
let repository: any NotificationRepository = NotificationRepositoryImpl.shared

repository.unreadCount                        // Se actualiza solo en SwiftUI
repository.notifications
try await repository.markAsRead(id: id)
NotificationRouter.shared.open(PushMessage(aviso)) // Navega y marca como leído
```

Los cambios se reflejan a la vez en la bandeja, la campana y la barra inferior. Si Supabase falla, se deshacen y se lanza el error.

### Qué ve el usuario

| La app está… | Resultado |
|---|---|
| Abierta | Banner de 5 segundos sin sonido y aviso en el Centro de notificaciones |
| Abierta, con una hoja del sistema encima | Aviso normal de iOS, porque el banner no se vería |
| Abierta en esa misma conversación | Solo el mensaje en vivo; el aviso queda leído |
| En segundo plano o cerrada | Aviso normal, con el botón **Marcar como leída** |

- El interruptor **Notificaciones push** detiene el envío a todos los dispositivos del usuario. Los avisos siguen llegando a la bandeja.
- El permiso de iOS se pide una sola vez, al arrancar. Si se rechazó, la pantalla de notificaciones ofrece abrir Ajustes.
- Al cerrar sesión, el dispositivo se desvincula y se retira todo. Cada paso espera 3 segundos como máximo, así que un fallo de red no impide salir.

### Identificador del dispositivo

Se usa el Firebase Installation ID (FID), igual que en Android. Llega por `messaging(_:didReceiveRegistration:)` y requiere `FirebaseMessagingInstallationIdEnabled` en `Info.plist`. No uses `token()`, `deleteToken()` ni `didReceiveRegistrationToken`: están obsoletos.

## 6. Diferencias con Android

Son propias de iOS y no tienen arreglo en la app:

- **No hay canales.** El usuario activa o silencia todos los avisos a la vez.
- **Con la app cerrada o en segundo plano no se puede descartar un aviso de otra cuenta**, porque lo muestra el sistema. Se evita desvinculando el dispositivo al salir. Si aun así llega uno, al tocarlo no se abre nada.
- **iOS agrupa los avisos a su manera.**
- **La app no se entera de lo que llega en segundo plano.** Por eso recarga la bandeja al volver a primer plano.

## 7. Solución de problemas

| Síntoma | Causa probable |
|---|---|
| La consola dice "APNs rechazó el registro" | La app se firmó sin permiso de push: paso 5 de la sección 1 |
| La consola dice "Falta GoogleService-Info.plist" | El archivo no está en `TrustedRoomie/` |
| No hay filas con `platform = 'ios'` | No hay sesión, o faltan los pasos de la sección 1 |
| `THIRD_PARTY_AUTH_ERROR` en los logs de la función | Falta la clave APNs en Firebase, o su Key ID o Team ID no son correctos |
| `SENDER_ID_MISMATCH` | `GoogleService-Info.plist` y la clave del servidor son de proyectos de Firebase distintos |
| El aviso llega sin el botón **Marcar como leída** | En el servidor está la versión anterior de la función: sección 2 |
| `{"sent":0,"failed":0}` | El usuario no tiene dispositivos o desactivó las notificaciones push |
| `sent: 1`, pero no aparece | Permiso denegado en Ajustes, o un modo de concentración activo |
| Xcode no puede firmar la app para un iPhone | El permiso de push está activado sin membresía: vuelve a limitarlo al simulador |

Los logs de la función se ven en el servidor:

```bash
docker compose logs --tail 50 functions
```
