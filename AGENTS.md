# AGENTS.md
- Mapa: apps/web (HTML/CSS/JS), apps/mobile (Flutter), apps/api (Node+Express), docs/ (decisiones) y scripts/ (verificación).
- Verifica con ./scripts/check.sh antes de cada commit; el hook pre-commit lo ejecuta.
- Web: node --check en los .js tocados y node --test en apps/web/tests/.
- Flutter: flutter test; API: node --test. No agregues otro framework.
- Lee docs/ antes de proponer; una decisión nueva se agrega a la tabla de su documento con número D-, C- o M-.
- Plan primero: propón el plan en pasos y no escribas código hasta que se apruebe.
- Una rama por tema (feat/<n>-<tema>) desde dev; nunca hagas push a main.
- Nunca: secretos en el repositorio (llaves de servicio, .env, keystore), desactivar el hook, ni borrar o debilitar pruebas para que pasen.
