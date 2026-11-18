// Analisis con IA del resultado de un test psicometrico.
//
// La clave de Gemini vive como secreto de Supabase
// (`supabase secrets set GEMINI_API_KEY=...`); nunca viaja a la app.
//
// Entrada (JSON):
//   { idCita, idPsicologo, instrumento, puntaje, maximo, respuestas, nota? }
// Salida (JSON):
//   { resumen, sugerencias[], prioridad, restantes }
//
// El modelo no razona en voz alta: se le exige llamar a la tool y devolver
// solo el contenido de la sugerencia.
//
// PENDIENTE: verificar el endpoint y el nombre del modelo contra
// `_Contexto/Skills/Skill_Gemini_API_Function_Calling.md`. Aqui se usa el
// REST clasico `generateContent` con `functionDeclarations`, que es estable;
// el SDK nuevo del vault (`interactions.create`) no tiene REST documentado en
// esa nota.

const GEMINI_MODEL = Deno.env.get("GEMINI_MODEL") ?? "gemini-3.6-flash";
const GEMINI_KEY = Deno.env.get("GEMINI_API_KEY") ?? "";
const SUPABASE_URL = Deno.env.get("SUPABASE_URL") ?? "";
const SERVICE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
const LIMITE_DIARIO = 20;

const SISTEMA = `Eres un asistente clinico que ayuda a un psicologo a leer el
resultado de un cuestionario psicometrico. Hablas con el profesional, no con
el paciente. Su funcion es sugerir como abordar la sesion: que explorar, que
preguntar y que recursos considerar.

Reglas:
- No diagnostiques. La sugerencia orienta, no reemplaza el juicio clinico.
- No expliques tu razonamiento ni muestres pasos intermedios. Devuelve solo
  la sugerencia, en espanol, en segunda persona y con tono profesional.
- Nunca inventes datos que no esten en las respuestas.
- Si el puntaje es alto o aparecen respuestas de riesgo (ideacion suicida,
  autolesion), dilo primero y sugiere valoracion del riesgo de forma explicita.
- Usa la tool guardar_sugerencia y no respondas con texto libre.`;

const TOOL = {
  functionDeclarations: [
    {
      name: "guardar_sugerencia",
      description:
        "Guarda la sugerencia clinica para la sesion. Es la unica salida valida.",
      parameters: {
        type: "object",
        properties: {
          resumen: {
            type: "string",
            description: "Lectura breve del resultado, en una o dos frases.",
          },
          sugerencias: {
            type: "array",
            items: { type: "string" },
            description: "Tres a cinco acciones concretas para la sesion.",
          },
          prioridad: {
            type: "string",
            enum: ["baja", "media", "alta"],
            description: "Urgencia de revisar el resultado antes de la sesion.",
          },
        },
        required: ["resumen", "sugerencias", "prioridad"],
      },
    },
  ],
};

interface Entrada {
  idCita: number;
  idPsicologo: number;
  instrumento: string;
  puntaje: number;
  maximo: number;
  respuestas: Record<string, string>;
  nota?: string;
}

function json(cuerpo: unknown, status = 200): Response {
  return new Response(JSON.stringify(cuerpo), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

async function rest(path: string, init: RequestInit): Promise<Response> {
  return await fetch(`${SUPABASE_URL}/rest/v1/${path}`, {
    ...init,
    headers: {
      apikey: SERVICE_KEY,
      Authorization: `Bearer ${SERVICE_KEY}`,
      "Content-Type": "application/json",
      ...(init.headers ?? {}),
    },
  });
}

async function idTest(instrumento: string): Promise<number | null> {
  const respuesta = await rest(
    `test_psicometrico?codigo=eq.${encodeURIComponent(instrumento)}&select=id_test`,
    { method: "GET" },
  );
  if (!respuesta.ok) return null;
  const filas = await respuesta.json();
  return filas.length > 0 ? filas[0].id_test : null;
}

async function registrarConsumo(idPsicologo: number): Promise<number> {
  const respuesta = await rest("rpc/registrar_consumo_ia", {
    method: "POST",
    body: JSON.stringify({ p_psicologo: idPsicologo, p_limite: LIMITE_DIARIO }),
  });
  if (!respuesta.ok) {
    const texto = await respuesta.text();
    if (texto.includes("Limite diario")) {
      throw new Error(
        `Se alcanzo el limite de ${LIMITE_DIARIO} mensajes de IA por dia.`,
      );
    }
    throw new Error(`No se pudo registrar el consumo: ${texto}`);
  }
  return Number(await respuesta.json());
}

async function guardarAnalisis(
  entrada: Entrada,
  sugerencia: Record<string, unknown>,
): Promise<string | null> {
  const respuesta = await rest(
    "analisis_test_ia?on_conflict=id_cita,instrumento",
    {
      method: "POST",
      headers: { Prefer: "resolution=merge-duplicates,return=minimal" },
      body: JSON.stringify({
        id_cita: entrada.idCita,
        id_psicologo: entrada.idPsicologo,
        id_test: await idTest(entrada.instrumento),
        instrumento: entrada.instrumento,
        puntaje: entrada.puntaje,
        sugerencia,
        modelo: GEMINI_MODEL,
      }),
    },
  );
  return respuesta.ok ? null : await respuesta.text();
}

function promptUsuario(entrada: Entrada): string {
  const respuestas = Object.entries(entrada.respuestas)
    .map(([item, valor]) => `- ${item}: ${valor}`)
    .join("\n");
  const nota = entrada.nota?.trim()
    ? `\n\nNota clinica de la sesion:\n${entrada.nota.trim()}`
    : "";
  return `Instrumento: ${entrada.instrumento}
Puntaje: ${entrada.puntaje} de ${entrada.maximo}
Respuestas:
${respuestas}${nota}`;
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return json({ error: "Metodo no permitido" }, 405);
  if (!GEMINI_KEY) {
    return json({ error: "La IA no esta configurada (GEMINI_API_KEY)." }, 503);
  }
  if (!SUPABASE_URL || !SERVICE_KEY) {
    return json({ error: "Faltan credenciales de Supabase." }, 500);
  }

  let entrada: Entrada;
  try {
    entrada = await req.json();
  } catch {
    return json({ error: "Cuerpo invalido." }, 400);
  }
  if (!entrada?.idCita || !entrada?.idPsicologo || !entrada?.instrumento) {
    return json({ error: "Faltan idCita, idPsicologo o instrumento." }, 400);
  }

  let restantes: number;
  try {
    restantes = await registrarConsumo(entrada.idPsicologo);
  } catch (error) {
    return json({ error: (error as Error).message }, 429);
  }

  const llamada = await fetch(
    `https://generativelanguage.googleapis.com/v1beta/models/${GEMINI_MODEL}:generateContent?key=${GEMINI_KEY}`,
    {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        systemInstruction: { parts: [{ text: SISTEMA }] },
        contents: [{ role: "user", parts: [{ text: promptUsuario(entrada) }] }],
        tools: [TOOL],
        toolConfig: {
          functionCallingConfig: {
            mode: "ANY",
            allowedFunctionNames: ["guardar_sugerencia"],
          },
        },
      }),
    },
  );

  if (!llamada.ok) {
    const detalle = await llamada.text();
    return json(
      { error: `Gemini respondio ${llamada.status}`, detalle },
      502,
    );
  }

  const cuerpo = await llamada.json();
  const partes = cuerpo?.candidates?.[0]?.content?.parts ?? [];
  const llamadaTool = partes.find((parte: { functionCall?: unknown }) =>
    parte.functionCall
  );

  if (!llamadaTool?.functionCall?.args) {
    return json({ error: "La IA no devolvio la sugerencia esperada." }, 502);
  }

  const sugerencia = llamadaTool.functionCall.args as Record<string, unknown>;
  const errorGuardado = await guardarAnalisis(entrada, sugerencia);

  return json({
    resumen: sugerencia.resumen,
    sugerencias: sugerencia.sugerencias,
    prioridad: sugerencia.prioridad,
    restantes,
    guardado: errorGuardado === null,
    detalle: errorGuardado,
  });
});
