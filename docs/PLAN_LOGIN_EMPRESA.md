---
id: GES-ADM-01
titulo: Acceso de administrador y aprobacion de psicologos
version: 1.0.0
estado: implementado
fecha: 2026-11-24
autores: []
revisores: []
base: ISO/IEC/IEEE 15289:2019 (guia, no obligatoria)
---

# Acceso de administrador y aprobacion de psicologos

## Lector y decision

Lo lee quien mantenga el portal administrativo. Documenta el acceso de
administradores globales y la aprobacion de solicitudes de psicologos.

## Objetivo

1. Al abrir la app, mostrar el acceso de administracion.
2. Permitir que un administrador global vea y acepte solicitudes pendientes.

## Decisiones cerradas

| Tema | Decision |
| :-- | :-- |
| Quien aprueba | Administrador global, validado por `public.es_administrador()` |
| Autenticacion | Supabase Auth; la cuenta debe tener rol `ADMINISTRADOR` |
| Listado | Solicitudes `PENDIENTE`, limitadas por las politicas RLS |
| Aprobacion | `public.aprobar_solicitud_psicologo(p_id_usuario)` recibe `id_usuario` |
| Alta de administradores | Se realiza por el proceso administrativo existente; no hay registro publico |

## Implementacion

| Parte | Archivo |
| :-- | :-- |
| Arranque y restauracion de sesion | `lib/main.dart` |
| Login y validacion del rol global | `lib/admin_login_screen.dart`, `lib/repositories/admin_service.dart` |
| Listado y aprobacion | `lib/admin_requests_screen.dart`, `lib/repositories/admin_service.dart` |
| Pruebas | `test/company_login_test.dart`, `test/admin_requests_test.dart` |

## Verificacion

- Se ejecutan `flutter analyze` y la prueba enfocada del portal administrativo.
- La aprobacion real requiere una cuenta `ADMINISTRADOR` y las politicas/RPC
  existentes habilitadas en la base.

## Criterios de aceptacion

- **CA-01**: Al abrir la app se muestra el acceso de administrador.
- **CA-02**: Una cuenta sin rol global de administrador no accede al panel.
- **CA-03**: El panel lista solicitudes pendientes con su `id_usuario`.
- **CA-04**: Aceptar llama la RPC global con el `id_usuario` correcto.
- **CA-05**: La base actualiza estado, revisador, fecha y rol; la app no los
  escribe directamente.
- **CA-06**: Un error se muestra y no deja el boton en carga perpetua.

## Riesgos

- **RSK-01**: La cuenta debe tener rol `ADMINISTRADOR` en `public.usuario`.
- **RSK-02**: La base remota debe tener las politicas RLS y la RPC habilitadas.
