/// Enfoques terapeuticos que ofrece el formulario de alta.
///
/// Vive en `core` porque lo usan el registro y la pantalla de perfil. Antes
/// estaba escrito dentro de `_RegisterScreenState`, asi que el perfil habria
/// tenido una segunda copia y las dos listas podian separarse con el tiempo.
///
/// Es un catalogo de sugerencias, no una restriccion: un perfil puede tener
/// guardado un enfoque que no este aqui (lo cargaron antes de este archivo o
/// por otra via), y la pantalla lo muestra igual.
const List<String> enfoquesTerapeuticos = <String>[
  'TCC (Cognitivo-Conductual)',
  'Humanista / Gestalt',
  'Sistémica Familiar',
  'Mindfulness & ACT',
  'Psicodinámica Breve',
  'EMDR / Trauma',
  'Neuropsicología',
];
