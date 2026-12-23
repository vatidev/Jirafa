@echo off
rem Jirafa - copies the League of Legends skins you own to the clipboard,
rem ready to paste on https://skinscatalog.com/. The Python code is at the end of this file.
setlocal
cd /d "%~dp0"
chcp 65001 >nul
set PYTHONDONTWRITEBYTECODE=1
set "PYDIR=%LOCALAPPDATA%\Jirafa\python"
set "PY="
set "CODE=1"

call :find_python
if not defined PY call :download_python
if not defined PY goto end

%PY% -c "import sys; f = sys.argv[1]; src = open(f, encoding='utf-8').read().split('#' + '## PYTHON ###\n', 1)[1]; exec(compile(src, f, 'exec'))" "%~f0"
set "CODE=%errorlevel%"

:end
echo.
pause
exit /b %CODE%

:find_python
set "CHECK=import sys, ssl, ctypes; sys.exit(sys.version_info < (3, 8))"
for %%P in ("python" "py -3") do if not defined PY %%~P -c "%CHECK%" >nul 2>&1 && set "PY=%%~P"
if not defined PY if exist "%PYDIR%\python.exe" set PY="%PYDIR%\python.exe"
exit /b

:download_python
rem No Python on this PC: download the official embeddable Python 3.12 (about 11 MB) into
rem %LOCALAPPDATA%\Jirafa\python. Nothing is installed and no admin rights are needed;
rem delete that folder to remove it.
set "ARCH=amd64"
set "SHA=4ACBED6DD1C744B0376E3B1CF57CE906F9DC9E95E68824584C8099A63025A3C3"
if /i "%PROCESSOR_ARCHITECTURE%"=="ARM64" (
    set "ARCH=arm64"
    set "SHA=3065EFC3D382D1CDA66757AC71ADE11904FA6E350F5A97EB74811ACD71BA5532"
)
if /i "%PROCESSOR_ARCHITECTURE%"=="x86" if not defined PROCESSOR_ARCHITEW6432 (
    set "ARCH=win32"
    set "SHA=084B9EB24CB848605C895D05B738FBC2572EFC8B4C18C415A824065864A2B853"
)
set "ZIP=%TEMP%\jirafa-python-%RANDOM%.zip"
echo Python was not found. Downloading Python 3.12 from python.org (only the first time, about 11 MB)...
curl.exe -fsSL --retry 2 -o "%ZIP%" "https://www.python.org/ftp/python/3.12.10/python-3.12.10-embed-%ARCH%.zip"
if errorlevel 1 (
    echo Download failed. Check your connection, or install Python 3 from https://www.python.org/downloads/
    exit /b
)
set "GOT="
for /f "skip=1 delims=" %%H in ('certutil -hashfile "%ZIP%" SHA256 ^| findstr /r "^[0-9a-fA-F ]*$"') do if not defined GOT set "GOT=%%H"
set "GOT=%GOT: =%"
if /i not "%GOT%"=="%SHA%" (
    del "%ZIP%" >nul 2>&1
    echo The downloaded file is not the official one. Nothing was installed.
    exit /b
)
if not exist "%PYDIR%" mkdir "%PYDIR%"
tar -xf "%ZIP%" -C "%PYDIR%"
del "%ZIP%" >nul 2>&1
if not exist "%PYDIR%\python.exe" (
    echo Could not unpack Python. Install Python 3 from https://www.python.org/downloads/
    exit /b
)
set PY="%PYDIR%\python.exe"
echo Done.
echo.
exit /b

### PYTHON ###
# Jirafa 1.0 - https://skinscatalog.com/
#
# Reads the skins you own from the League client running on this PC and copies them to the
# clipboard. It makes a single read-only request to the client on 127.0.0.1: it doesn't
# change anything in the client and doesn't send your data anywhere.
#
# Jirafa isn't endorsed by Riot Games and doesn't reflect the views or opinions of Riot
# Games or anyone officially involved in producing or managing Riot Games properties.
# Riot Games, and all associated properties are trademarks or registered trademarks of
# Riot Games, Inc.
import base64
import ctypes
import json
import os
import ssl
import string
import sys
from datetime import datetime, timezone
from pathlib import Path
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen

INVENTORY = "/lol-inventory/v2/inventory/CHAMPION_SKIN"
INSTALL_DIRS = (
    r"Riot Games\League of Legends",
    r"Program Files\Riot Games\League of Legends",
    r"Program Files (x86)\Riot Games\League of Legends",
    r"Games\Riot Games\League of Legends",
)

MESSAGES = {
    "en": {
        "not_found": "Export failed. League Client was not found. Open League of Legends, log in, and try again.",
        "http_error": "Export failed. League Client returned HTTP error {code}.",
        "no_connection": "Export failed. Could not connect to League Client. Make sure it is open and you are logged in. Details: {error}",
        "error": "Export failed. Details: {error}",
        "copied": "Export completed. The collection has been copied to the clipboard.",
        "no_skins": "This account has no skins.",
    },
    "es": {
        "not_found": "La exportación ha fallado. No se ha encontrado el cliente de League of Legends. Abre el juego, inicia sesión y vuelve a intentarlo.",
        "http_error": "La exportación ha fallado. El cliente de League of Legends devolvió el error HTTP {code}.",
        "no_connection": "La exportación ha fallado. No se ha podido conectar con el cliente de League of Legends. Comprueba que esté abierto y que hayas iniciado sesión. Detalles: {error}",
        "error": "La exportación ha fallado. Detalles: {error}",
        "copied": "Exportación completada. La colección se ha copiado al portapapeles.",
        "no_skins": "Esta cuenta no tiene skins.",
    },
    "pt": {
        "not_found": "A exportação falhou. O cliente do League of Legends não foi encontrado. Abra o jogo, faça login e tente novamente.",
        "http_error": "A exportação falhou. O cliente do League of Legends retornou o erro HTTP {code}.",
        "no_connection": "A exportação falhou. Não foi possível conectar ao cliente do League of Legends. Verifique se ele está aberto e se você fez login. Detalhes: {error}",
        "error": "A exportação falhou. Detalhes: {error}",
        "copied": "Exportação concluída. A coleção foi copiada para a área de transferência.",
        "no_skins": "Esta conta não tem skins.",
    },
    "fr": {
        "not_found": "L'exportation a échoué. Le client League of Legends est introuvable. Ouvrez le jeu, connectez-vous et réessayez.",
        "http_error": "L'exportation a échoué. Le client League of Legends a renvoyé l'erreur HTTP {code}.",
        "no_connection": "L'exportation a échoué. Impossible de se connecter au client League of Legends. Vérifiez qu'il est ouvert et que vous êtes connecté. Détails : {error}",
        "error": "L'exportation a échoué. Détails : {error}",
        "copied": "Exportation terminée. La collection a été copiée dans le presse-papiers.",
        "no_skins": "Ce compte n'a aucun skin.",
    },
    "de": {
        "not_found": "Export fehlgeschlagen. Der League-of-Legends-Client wurde nicht gefunden. Öffne das Spiel, melde dich an und versuche es erneut.",
        "http_error": "Export fehlgeschlagen. Der League-of-Legends-Client hat den HTTP-Fehler {code} zurückgegeben.",
        "no_connection": "Export fehlgeschlagen. Keine Verbindung zum League-of-Legends-Client. Prüfe, ob er geöffnet ist und du angemeldet bist. Details: {error}",
        "error": "Export fehlgeschlagen. Details: {error}",
        "copied": "Export abgeschlossen. Die Sammlung wurde in die Zwischenablage kopiert.",
        "no_skins": "Dieses Konto hat keine Skins.",
    },
    "it": {
        "not_found": "Esportazione non riuscita. Client di League of Legends non trovato. Apri il gioco, accedi e riprova.",
        "http_error": "Esportazione non riuscita. Il client di League of Legends ha restituito l'errore HTTP {code}.",
        "no_connection": "Esportazione non riuscita. Impossibile connettersi al client di League of Legends. Controlla che sia aperto e di aver effettuato l'accesso. Dettagli: {error}",
        "error": "Esportazione non riuscita. Dettagli: {error}",
        "copied": "Esportazione completata. La collezione è stata copiata negli appunti.",
        "no_skins": "Questo account non ha skin.",
    },
    "pl": {
        "not_found": "Eksport nie powiódł się. Nie znaleziono klienta League of Legends. Uruchom grę, zaloguj się i spróbuj ponownie.",
        "http_error": "Eksport nie powiódł się. Klient League of Legends zwrócił błąd HTTP {code}.",
        "no_connection": "Eksport nie powiódł się. Nie można połączyć się z klientem League of Legends. Sprawdź, czy jest uruchomiony i czy jesteś zalogowany. Szczegóły: {error}",
        "error": "Eksport nie powiódł się. Szczegóły: {error}",
        "copied": "Eksport zakończony. Kolekcja została skopiowana do schowka.",
        "no_skins": "To konto nie ma skórek.",
    },
    "tr": {
        "not_found": "Dışa aktarma başarısız. League of Legends istemcisi bulunamadı. Oyunu aç, giriş yap ve tekrar dene.",
        "http_error": "Dışa aktarma başarısız. League of Legends istemcisi HTTP {code} hatası döndürdü.",
        "no_connection": "Dışa aktarma başarısız. League of Legends istemcisine bağlanılamadı. Açık olduğundan ve giriş yaptığından emin ol. Ayrıntılar: {error}",
        "error": "Dışa aktarma başarısız. Ayrıntılar: {error}",
        "copied": "Dışa aktarma tamamlandı. Koleksiyon panoya kopyalandı.",
        "no_skins": "Bu hesapta kostüm yok.",
    },
    "ru": {
        "not_found": "Экспорт не удался. Клиент League of Legends не найден. Откройте игру, войдите в аккаунт и попробуйте снова.",
        "http_error": "Экспорт не удался. Клиент League of Legends вернул ошибку HTTP {code}.",
        "no_connection": "Экспорт не удался. Не удалось подключиться к клиенту League of Legends. Убедитесь, что он открыт и вы вошли в аккаунт. Подробности: {error}",
        "error": "Экспорт не удался. Подробности: {error}",
        "copied": "Экспорт завершён. Коллекция скопирована в буфер обмена.",
        "no_skins": "На этом аккаунте нет образов.",
    },
    "ko": {
        "not_found": "내보내기에 실패했습니다. 리그 오브 레전드 클라이언트를 찾을 수 없습니다. 게임을 실행하고 로그인한 뒤 다시 시도하세요.",
        "http_error": "내보내기에 실패했습니다. 리그 오브 레전드 클라이언트가 HTTP 오류 {code}을(를) 반환했습니다.",
        "no_connection": "내보내기에 실패했습니다. 리그 오브 레전드 클라이언트에 연결할 수 없습니다. 클라이언트가 실행 중이고 로그인되어 있는지 확인하세요. 세부 정보: {error}",
        "error": "내보내기에 실패했습니다. 세부 정보: {error}",
        "copied": "내보내기가 완료되었습니다. 컬렉션이 클립보드에 복사되었습니다.",
        "no_skins": "이 계정에는 스킨이 없습니다.",
    },
    "ja": {
        "not_found": "エクスポートに失敗しました。リーグ・オブ・レジェンドのクライアントが見つかりません。ゲームを起動してログインし、もう一度お試しください。",
        "http_error": "エクスポートに失敗しました。クライアントが HTTP エラー {code} を返しました。",
        "no_connection": "エクスポートに失敗しました。クライアントに接続できません。起動してログインしているか確認してください。詳細: {error}",
        "error": "エクスポートに失敗しました。詳細: {error}",
        "copied": "エクスポートが完了しました。コレクションをクリップボードにコピーしました。",
        "no_skins": "このアカウントにはスキンがありません。",
    },
    "zh": {
        "not_found": "导出失败。未找到英雄联盟客户端。请打开游戏并登录后重试。",
        "http_error": "导出失败。英雄联盟客户端返回了 HTTP 错误 {code}。",
        "no_connection": "导出失败。无法连接到英雄联盟客户端。请确认客户端已打开并已登录。详情：{error}",
        "error": "导出失败。详情：{error}",
        "copied": "导出完成。收藏已复制到剪贴板。",
        "no_skins": "该账号没有皮肤。",
    },
}


def windows_language():
    buffer = ctypes.create_unicode_buffer(85)
    try:
        if ctypes.windll.kernel32.GetUserDefaultLocaleName(buffer, len(buffer)):
            code = buffer.value.lower().split("-")[0]
            if code in MESSAGES:
                return code
    except (AttributeError, OSError):
        pass
    return "en"


LANGUAGE = windows_language()


def say(key, **values):
    print(MESSAGES[LANGUAGE][key].format(**values))


def find_lockfile():
    # League can be installed on any drive.
    for letter in string.ascii_uppercase:
        drive = f"{letter}:\\"
        if not os.path.exists(drive):
            continue
        for folder in INSTALL_DIRS:
            lockfile = Path(drive, folder, "lockfile")
            if lockfile.is_file():
                return lockfile
    return None


def fetch_skins(lockfile):
    _, _, port, password, _ = lockfile.read_text(encoding="utf-8").strip().split(":")
    if not port.isdigit():
        raise ValueError(f"invalid port in {lockfile}")
    token = base64.b64encode(f"riot:{password}".encode()).decode("ascii")
    request = Request(
        f"https://127.0.0.1:{port}{INVENTORY}",
        headers={"Authorization": f"Basic {token}", "Accept": "application/json"},
    )
    # The client uses a self-signed certificate from Riot, so it isn't verified.
    # The connection never leaves this PC.
    with urlopen(request, context=ssl._create_unverified_context(), timeout=20) as response:
        return json.load(response)


def purchase_date(value):
    """The purchase date as YYYY-MM-DD, or "" if the client doesn't have one."""
    if isinstance(value, (int, float)) and value:
        seconds = value / 1000 if value > 10_000_000_000 else value
        return datetime.fromtimestamp(seconds, tz=timezone.utc).strftime("%Y-%m-%d")
    text = str(value or "").strip()
    # Dates look like 20231105T120000.000Z, which fromisoformat can't read before Python 3.11.
    for fmt in ("%Y%m%dT%H%M%S.%fZ", "%Y%m%dT%H%M%SZ"):
        try:
            return datetime.strptime(text, fmt).strftime("%Y-%m-%d")
        except ValueError:
            pass
    try:
        return datetime.fromisoformat(text.replace("Z", "+00:00")).strftime("%Y-%m-%d")
    except ValueError:
        return ""


def owned_collection(skins):
    """{skin id: purchase date} for the skins the account really owns."""
    collection = {}
    for skin in skins:
        skin_id = str(skin.get("itemId") or skin.get("skinId") or skin.get("id") or "")
        # League Classic skins (60001301 and up) are given to every account.
        if not skin_id.isdigit() or 60_000_000 <= int(skin_id) < 61_000_000:
            continue
        # Rentals and free rotation skins don't count.
        ownership = str(skin.get("ownershipType", "")).upper()
        if not (ownership == "OWNED" if ownership else skin.get("owned") is True):
            continue
        collection[skin_id] = purchase_date(skin.get("purchaseDate"))
    return collection


def copy_to_clipboard(text):
    CF_UNICODETEXT = 13
    GMEM_MOVEABLE = 0x0002
    data = (text + "\0").encode("utf-16-le")

    kernel32 = ctypes.windll.kernel32
    user32 = ctypes.windll.user32
    kernel32.GlobalAlloc.argtypes = [ctypes.c_uint, ctypes.c_size_t]
    kernel32.GlobalAlloc.restype = ctypes.c_void_p
    kernel32.GlobalLock.argtypes = [ctypes.c_void_p]
    kernel32.GlobalLock.restype = ctypes.c_void_p
    kernel32.GlobalUnlock.argtypes = [ctypes.c_void_p]
    kernel32.GlobalFree.argtypes = [ctypes.c_void_p]
    user32.OpenClipboard.argtypes = [ctypes.c_void_p]
    user32.SetClipboardData.argtypes = [ctypes.c_uint, ctypes.c_void_p]
    user32.SetClipboardData.restype = ctypes.c_void_p

    memory = kernel32.GlobalAlloc(GMEM_MOVEABLE, len(data))
    if not memory:
        raise ctypes.WinError()
    handed_over = False
    try:
        pointer = kernel32.GlobalLock(memory)
        if not pointer:
            raise ctypes.WinError()
        try:
            ctypes.memmove(pointer, data, len(data))
        finally:
            kernel32.GlobalUnlock(memory)

        if not user32.OpenClipboard(None):
            raise ctypes.WinError()
        try:
            if not user32.EmptyClipboard() or not user32.SetClipboardData(CF_UNICODETEXT, memory):
                raise ctypes.WinError()
            handed_over = True  # the clipboard frees it from now on
        finally:
            user32.CloseClipboard()
    finally:
        if not handed_over:
            kernel32.GlobalFree(memory)


def main():
    lockfile = find_lockfile()
    if not lockfile:
        say("not_found")
        return 1
    try:
        collection = owned_collection(fetch_skins(lockfile))
        if not collection:
            say("no_skins")
            return 0
        copy_to_clipboard(json.dumps(collection, indent=2))
    except HTTPError as error:
        say("http_error", code=error.code)
        return 1
    except (URLError, TimeoutError) as error:
        say("no_connection", error=error)
        return 1
    except Exception as error:
        say("error", error=error)
        return 1
    count = len(collection)
    print(MESSAGES[LANGUAGE]["copied"], f"({count} skin{'' if count == 1 else 's'})")
    return 0


sys.exit(main())
