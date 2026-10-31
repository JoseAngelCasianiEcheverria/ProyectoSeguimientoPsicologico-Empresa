import 'package:flutter/services.dart';

// Reglas de entrada compartidas por todos los formularios del proyecto.
//
// Cada campo tiene dos protecciones:
//  1. Un FILTRO de teclado (inputFormatters): impide ESCRIBIR caracteres que
//     no corresponden al dato (ej. letras en un teléfono, números en un nombre).
//  2. Un VALIDADOR: revisa el valor completo al presionar el botón de enviar
//     (también cubre valores pegados o con formato incorrecto).

class InputRules {
  const InputRules._();

  // ---------------------------------------------------------------------------
  // Filtros de teclado
  // ---------------------------------------------------------------------------

  // Convierte lo que se escribe a MAYÚSCULAS (códigos e identificadores).
  static final TextInputFormatter _upperCase = TextInputFormatter.withFunction(
    (oldValue, newValue) =>
        newValue.copyWith(text: newValue.text.toUpperCase()),
  );

  // Nombre de persona: solo letras (con tildes y ñ), espacios, punto,
  // apóstrofo y guion. No acepta números ni símbolos.
  static final List<TextInputFormatter> personName = [
    FilteringTextInputFormatter.allow(RegExp(r"[A-Za-zÁÉÍÓÚÜÑáéíóúüñ .'\-]")),
    LengthLimitingTextInputFormatter(60),
  ];

  // Título profesional: letras, espacios y signos básicos (. , - / & ( )).
  static final List<TextInputFormatter> professionalTitle = [
    FilteringTextInputFormatter.allow(
      RegExp(r'[A-Za-zÁÉÍÓÚÜÑáéíóúüñ .,\-/&()]'),
    ),
    LengthLimitingTextInputFormatter(80),
  ];

  // Número de colegiatura: letras, números, guion y barra. Sin espacios.
  static final List<TextInputFormatter> licenseNumber = [
    FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9\-/]')),
    _upperCase,
    LengthLimitingTextInputFormatter(20),
  ];

  // Correo: no deja escribir espacios.
  static final List<TextInputFormatter> email = [
    FilteringTextInputFormatter.deny(RegExp(r'\s')),
    LengthLimitingTextInputFormatter(254),
  ];

  // Teléfono: solo números, "+" y espacios.
  static final List<TextInputFormatter> phone = [
    FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')),
    LengthLimitingTextInputFormatter(18),
  ];

  // Código de empresa: letras, números y guion, en mayúsculas.
  static final List<TextInputFormatter> organizationCode = [
    FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9\-]')),
    _upperCase,
    LengthLimitingTextInputFormatter(30),
  ];

  // Identificador tributario (RUT / NIT / NIF): letras, números, punto y
  // guion, en mayúsculas. Sin espacios.
  static final List<TextInputFormatter> taxId = [
    FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9.\-]')),
    _upperCase,
    LengthLimitingTextInputFormatter(20),
  ];

  // Nombre comercial de la empresa: letras, números y signos de razón social.
  static final List<TextInputFormatter> companyName = [
    FilteringTextInputFormatter.allow(
      RegExp(r"[A-Za-zÁÉÍÓÚÜÑáéíóúüñ0-9 .,&'\-]"),
    ),
    LengthLimitingTextInputFormatter(80),
  ];

  // Texto libre largo (sector y enfoque): solo se limita la longitud.
  static final List<TextInputFormatter> longText = [
    LengthLimitingTextInputFormatter(300),
  ];

  // Contraseña: sin espacios y con largo máximo.
  static final List<TextInputFormatter> password = [
    FilteringTextInputFormatter.deny(RegExp(r'\s')),
    LengthLimitingTextInputFormatter(64),
  ];

  // ---------------------------------------------------------------------------
  // Validadores
  // ---------------------------------------------------------------------------

  static final RegExp _emailPattern = RegExp(
    r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9\-]+(\.[A-Za-z0-9\-]+)*\.[A-Za-z]{2,}$',
  );

  static int _letters(String text) =>
      RegExp(r'[A-Za-zÁÉÍÓÚÜÑáéíóúüñ]').allMatches(text).length;

  // Nombre de persona: al menos nombre y apellido, solo letras.
  static String? Function(String?) personNameValidator(String emptyMessage) {
    return (value) {
      final text = (value ?? '').trim();
      if (text.isEmpty) return emptyMessage;
      final words = text
          .split(RegExp(r'\s+'))
          .where((word) => _letters(word) >= 2)
          .length;
      if (words < 2) return 'Escribe nombre y apellido, solo con letras.';
      return null;
    };
  }

  // Título profesional: solo letras, mínimo 3.
  static String? Function(String?) professionalTitleValidator(
    String emptyMessage,
  ) {
    return (value) {
      final text = (value ?? '').trim();
      if (text.isEmpty) return emptyMessage;
      if (_letters(text) < 3) return 'Ingresa un título profesional válido.';
      return null;
    };
  }

  // Colegiatura: de 4 a 20 caracteres y al menos un número (ej. CPSP-94812).
  static String? Function(String?) licenseNumberValidator(
    String emptyMessage,
  ) {
    return (value) {
      final text = (value ?? '').trim();
      if (text.isEmpty) return emptyMessage;
      if (text.length < 4 || !RegExp(r'[0-9]').hasMatch(text)) {
        return 'Usa un número válido (letras, números y guiones).';
      }
      return null;
    };
  }

  // Correo con formato usuario@dominio.ext.
  static String? Function(String?) emailValidator(String emptyMessage) {
    return (value) {
      final text = (value ?? '').trim();
      if (text.isEmpty) return emptyMessage;
      if (!_emailPattern.hasMatch(text)) return 'Ingresa un correo válido.';
      return null;
    };
  }

  // Teléfono: cuenta solo los dígitos, de 7 a 15.
  static String? phoneValidator(String? value) {
    final digits = (value ?? '').replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length < 7 || digits.length > 15) {
      return 'Ingresa un teléfono de contacto válido.';
    }
    return null;
  }

  // Código de empresa: de 4 a 30 caracteres (letras, números y guion).
  static String? Function(String?) organizationCodeValidator(
    String emptyMessage,
  ) {
    return (value) {
      final text = (value ?? '').trim();
      if (text.isEmpty) return emptyMessage;
      if (text.length < 4) {
        return 'Usa un código válido (letras, números y guiones).';
      }
      return null;
    };
  }

  // Identificador tributario: de 5 a 20 caracteres y al menos un número.
  static String? Function(String?) taxIdValidator(String emptyMessage) {
    return (value) {
      final text = (value ?? '').trim();
      if (text.isEmpty) return emptyMessage;
      if (text.length < 5 || !RegExp(r'[0-9]').hasMatch(text)) {
        return 'Ingresa un identificador válido (letras, números y guiones).';
      }
      return null;
    };
  }

  // Nombre comercial: al menos 2 caracteres y una letra o número.
  static String? Function(String?) companyNameValidator(String emptyMessage) {
    return (value) {
      final text = (value ?? '').trim();
      if (text.isEmpty) return emptyMessage;
      if (text.length < 2 || !RegExp(r'[A-Za-z0-9]').hasMatch(text)) {
        return 'Ingresa un nombre comercial válido.';
      }
      return null;
    };
  }

  // Contraseña nueva: mínimo 8 caracteres, con letras y números.
  static String? newPasswordValidator(String? value) {
    if (value == null || value.isEmpty) {
      return 'Ingresa una contraseña de administración.';
    }
    if (value.length < 8) return 'Usa al menos 8 caracteres.';
    if (!RegExp(r'[A-Za-z]').hasMatch(value) ||
        !RegExp(r'[0-9]').hasMatch(value)) {
      return 'Incluye letras y números.';
    }
    return null;
  }
}
