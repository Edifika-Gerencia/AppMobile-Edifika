# Edifika Mobile (residente)

App móvil Flutter de **Edifika** para residentes: propietarios (`OWNER`) e inquilinos (`TENANT`).
Los administradores usan la aplicación web; si intentan entrar a la app, el login los rechaza con ese aviso.

Toda la app consume el **API Gateway** de Edifika (`/api/v1/...`), que reenvía cada ruta a su microservicio.

## Requisitos

- Flutter 3.38.x (stable), con el Dart que trae Flutter (`C:\src\flutter\bin`)
- Android SDK + emulador (AVD `Medium_Phone_API_36.1`)

## Cómo ejecutar

```powershell
cd edifika_mobile
flutter pub get
flutter run -d emulator-5554
```

Por defecto apunta al gateway desplegado: `https://edifika-apigateway-6lbr.onrender.com/api/v1`
(el que usa la web desplegada en edifika-frontend.onrender.com). Para usar el gateway local (Docker o `start-all.ps1`):

```powershell
flutter run -d emulator-5554 --dart-define=API_BASE_URL=http://10.0.2.2:8080/api/v1
```

(`10.0.2.2` es el `localhost` de la PC desde el emulador; con un celular físico usa la IP de la PC.)

**Cuentas de prueba (seed de Docker, contraseña `Admin#12345`):** `mariaPropietario@edifika.com`,
`carlosPropietario@edifika.com`, etc. Solo ven datos si su edificio tiene Premium.

## Pestañas por rol

| Rol | Pestañas |
|---|---|
| `OWNER` | Inicio · Cuenta · **Gastos** · Reservas · Anuncios · Comunidad |
| `TENANT` | Inicio · Reservas · Anuncios · Comunidad |
| `ADMIN` / `SUPERADMIN` | Rechazado en el login (usa la web) |

## Endpoints que usa la app (vía API Gateway)

| Pantalla | Endpoint | Servicio |
|---|---|---|
| Login | `POST /authentication/sign-in` | IAM |
| Edificio y departamento | `GET /residential/my-units`, `GET /residential/buildings`, `GET /residential/units/{id}` | Residential |
| Inicio | `GET /payments/summary/me`, `GET /reservations`, `GET /notifications/user/{id}`, `GET /announcements` | varios |
| Mis deudas | `GET /payments/fees?unitId=`, `GET /payments/notices` | Payment |
| Informar pago | `POST /payments/notices` | Payment |
| Mis pagos | `GET /payments` | Payment |
| **Gastos** | `GET /payments/expenses?buildingId=&from=&to=`, `GET /payments/summary/me` | Payment |
| Reservas | `GET /common-areas`, `GET /common-areas/{id}/availability?date=`, `POST /reservations`, `PUT /reservations/{id}/cancel` | Reservation |
| Anuncios | `GET /announcements`, `POST /announcements/{id}/read` | Communication |
| Comunidad | `GET /posts?buildingId=`, `POST /posts` | Forum |
| Notificaciones | `GET /notifications/user/{id}`, `PATCH /notifications/{id}/read` | Notification |

### Pagos

El backend no cobra con tarjeta. El propietario paga por transferencia, depósito o Yape/Plin y
**informa el pago** con el número de operación. El cobro queda "En revisión" hasta que la
administración lo confirma en la web; entonces aparece en *Mis pagos* con su recibo.

### Gastos (solo propietario)

Resumen de solo lectura de en qué se usa el dinero del edificio (no es la gestión de gastos del administrador):

- **Tu cuota:** saldo por pagar, monto vencido y próximo vencimiento.
- **Gastó el edificio** en el periodo (este mes, 3 o 12 meses) y la parte estimada de tu departamento según su % de participación.
- **¿En qué se gastó?:** categorías (limpieza, mantenimiento, servicios, personal, seguridad, reparaciones, seguros, administración, otros) ordenadas por monto, con su porcentaje; al tocarlas se ven los gastos.
- **Últimos 6 meses:** gasto mensual del edificio.

El servicio Payment solo permite leer gastos al propietario (`OWNER`); por eso el inquilino no tiene esta pestaña.

## Pruebas

```powershell
flutter analyze
flutter test
```

Tras cambiar modelos `@freezed`: `dart run build_runner build --delete-conflicting-outputs`.
