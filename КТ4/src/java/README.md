# Испытания партии кабеля

Консольная программа регистрирует измерения, проверяет их по версии плана и сохраняет утверждённое решение ОТК. Команды работают с указанным файлом SQLite. Доступ к файлу определяется правами ОС. Идентификатор сотрудника в учебном примере выбирает роль и не удостоверяет личность.

## Сборка и создание базы

Откройте PowerShell в `src/java` распакованного архива. Нужны JDK 17 или новее и доступ к Maven Central для однократной загрузки двух библиотек. Проверено на JDK 26.0.2.1 с целевой версией Java 17, Xerial SQLite JDBC 3.45.1.0 (SQLite 3.45.1) и SLF4J API 1.7.36. Сборку выполняет javac. Для автоматических сквозных проверок нужен Python 3.8+ с sqlite3, для табличной функции контроля ссылок — SQLite 3.16+.

```powershell
New-Item -ItemType Directory -Force lib,build | Out-Null
Invoke-WebRequest https://repo.maven.apache.org/maven2/org/xerial/sqlite-jdbc/3.45.1.0/sqlite-jdbc-3.45.1.0.jar -OutFile lib/sqlite-jdbc.jar
Invoke-WebRequest https://repo.maven.apache.org/maven2/org/slf4j/slf4j-api/1.7.36/slf4j-api-1.7.36.jar -OutFile lib/slf4j-api.jar
javac --release 17 -encoding UTF-8 -d build *.java
$cp = (Resolve-Path build).Path + ';' + (Resolve-Path lib).Path + '/*'
java -cp $cp Main init practice.db ../../db
```

Для повторной инициализации задайте имя нового файла. Команда init выполняет schema.sql и seed.sql атомарно и возвращает "ready". В Linux/macOS разделитель classpath — двоеточие. Диагностические сообщения SLF4J о журналировании могут выводиться в stderr при успешном запуске.

## Работа с партией

```powershell
java -cp $cp Main show practice.db B2
java -cp $cp Main measure practice.db M5 S3 R1 E1 0 Ohm 2026-12-15T10:30:00+03:00
java -cp $cp Main measure practice.db M6 S3 R2 E1 1000 MOhm 2026-12-15T10:31:00+03:00
java -cp $cp Main approve practice.db B2 E2 PR2
java -cp $cp Main show practice.db B2
```

Порядок аргументов measure — идентификаторы измерения, образца, требования и сотрудника, числовое значение, единица и время. В начальном наборе для B2 отсутствуют оба показания. После первого остаётся пропуск R2, после второго проект решения принимает значение accepted. Команда approve сохраняет PR2. Последний show выводит status=accepted и запись approval с датой утверждения. Ошибка входа или нарушение ограничения завершают команду с кодом 2 и откатывают транзакцию.

## Повторение тестов

```powershell
java -cp $cp Verification example.json
python ../../tests/run.py $cp
```

Первая команда проверяет прежние алгоритмы на JSON, вторая создаёт отдельную временную базу, запускает команды в новых JVM и выполняет queries.sql. Ожидаемые значения и фактический протокол находятся в tests/test_cases.md. Для ручной проверки откройте practice.db в клиенте SQLite и выполните db/queries.sql. Первый запрос показывает покрытие плана, второй выводит решение и сотрудника, последний возвращает нарушения ссылок. Для повторного экспорта изображения откройте models/er_physical.drawio в diagrams.net и выберите экспорт в PNG.
