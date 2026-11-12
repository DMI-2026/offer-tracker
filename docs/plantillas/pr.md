# Plantilla de pull request

## Qué cambia

Describe el cambio en una o dos frases. Menciona el issue que cierra
(`Closes #N`) y los documentos o decisiones que toca (D-, C- o M-).

## Cómo se probó

- [ ] `./scripts/check.sh` termina en OK.
- [ ] Se probaron los casos normales y al menos un caso límite.
- [ ] En web: consola sin errores y enlaces internos correctos.
- [ ] En Flutter: `flutter test` en verde.
- [ ] En API: `node --test` en verde.

## Checklist

- [ ] El PR va de una rama del tema hacia `dev`, nunca hacia `main`.
- [ ] Un commit por tema, con el prefijo `feat:`, `fix:`, `docs:`, `chore:` o `test:`.
- [ ] No hay secretos, `.env`, llaves ni keystores en el cambio.
- [ ] Otra persona revisó y aprobó el PR.
