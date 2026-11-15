# AGENTS.md
- Ubica Flutter en apps/mobile, Node+Express en apps/api, decisiones en docs y verificación en scripts (D-02, D-03).
- Verifica con ./scripts/check.sh antes de cada commit; deja que el hook lo ejecute (C-04).
- Lee docs/ antes de proponer y registra ahí cada decisión nueva con su identificador (C-07).
- Propón un plan en pasos y espera su aprobación antes de escribir código (C-07).
- Trabaja una rama por issue con feat/<n>-<tema> o docs/<n>-<tema>; nunca hagas push a main (C-01, C-03).
- Prueba Flutter con flutter test y la API con node --test; no agregues otro framework (C-04, C-05).
- Nunca subas secretos, desactives el hook ni borres o debilites pruebas para que pasen (C-05, C-06).
