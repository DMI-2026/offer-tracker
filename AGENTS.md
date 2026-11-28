# AGENTS.md

- Mapa: apps/web (HTML/CSS/JS), apps/mobile (Flutter), apps/api (Node+Express), docs/ (decisiones) y scripts/ (verificación) (D-02, D-03).
- Verifica con ./scripts/check.sh antes de cada commit; deja que el hook pre-commit lo ejecute (C-04).
- Web: node --check en los .js tocados y node --test en apps/web/tests/.
- Flutter: flutter test y flutter analyze; API: node --test. No agregues otro framework (C-04, C-05).
- Lee docs/ antes de proponer; una decisión nueva se agrega a la tabla de su documento con número D-, C- o M- (C-07).
- Plan primero: propón el plan en pasos y espera su aprobación antes de escribir código (C-07).
- Una rama por tema (`feat/<n>-<tema>` o `docs/<n>-<tema>`) desde dev; nunca hagas push a main (C-01, C-03).
- Nunca subas secretos (llaves de servicio, .env, keystore), desactives el hook ni borres o debilites pruebas para que pasen (C-05, C-06).
