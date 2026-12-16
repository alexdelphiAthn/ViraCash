# Libro de estilo de base de datos de ViraCash

## Rutinas almacenadas

**Nunca se crean funciones almacenadas en la base de datos.** Toda rutina
nueva se define como procedimiento almacenado (`CREATE PROCEDURE`) y se
invoca con `CALL`. Para devolver un valor escalar, el procedimiento declara
un parámetro `OUT`. Esta regla se aplica a todos los motores y entornos.

Al sustituir una función existente, actualiza sus llamadas en SQL y Delphi
antes de retirarla. Las funciones incorporadas al motor SQL, como
`COALESCE`, se pueden usar normalmente.

Los procedimientos se definen en los scripts SQL idempotentes oficiales de
`ViraCash_web/DESARROLLOS EN CURSO` y se incorporan a la huella del esquema.
Desde Delphi se invocan a través de la capa de persistencia.
