/// Sala de teleconsulta de un psicologo.
///
/// Es una sala publica de Jitsi derivada solo del id del psicologo: no hace
/// falta cuenta, base de datos ni backend. Todas las citas virtuales de ese
/// psicologo comparten la misma sala.
///
/// shortcut: cualquiera con la URL puede entrar a la sala; migrar a enlaces
/// firmados o Google Meet (RF17) antes de usar datos clinicos reales.
String enlaceVideollamada(int idPsicologo) =>
    'https://meet.jit.si/mindjora-psicologo-$idPsicologo';
