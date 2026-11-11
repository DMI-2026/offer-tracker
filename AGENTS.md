# AGENTS.md
- Mapa: apps/mobile (Flutter), apps/api (Node+Express), docs/ (decisiones), scripts/ (verificación).
- Verifica con ./scripts/check.sh antes de cada commit; el hook pre-commit lo ejecuta.
- Lee docs/ antes de proponer; una decisión nueva se agrega a la tabla de su documento con número D-, C- o M-.
- Plan primero: propón el plan en pasos y no escribas código hasta que se apruebe.
- Una rama por issue (feat/<n>-<tema>); nunca hagas push a main.
- Flutter: pruebas con flutter test; API: pruebas con node --test. No agregues otro framework.
- Nunca: secretos en el repositorio (llaves de servicio, .env, keystore), desactivar el hook, ni borrar o debilitar pruebas para que pasen.
