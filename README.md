<p align="center"><img src="images/jirafa.png" width="120" alt="Jirafa"></p>

# Jirafa

Exports the League of Legends skins you own so you can see your collection on [Skins Catalog](https://skinscatalog.com/).

## 1. Export your skins

Download [jirafa.bat](https://github.com/vatidev/Jirafa/raw/main/jirafa.bat), open League of Legends, log in and double-click it. Your skins get copied to the clipboard.

![Jirafa copies your skins to the clipboard](images/1-export.png)

## 2. Paste them on Skins Catalog

Go to https://skinscatalog.com/, click **Paste collection data** and press Ctrl+V.

![Paste collection data on skinscatalog.com](images/2-paste.png)

## 3. Done

The skins you own now say **Owned**, and you can filter by the ones you're missing.

![Your collection on Skins Catalog](images/3-done.png)

## Is it safe?

Jirafa only makes one read-only request to the League client running on your PC (127.0.0.1). It doesn't change anything in the client and doesn't send your data anywhere.

If Python isn't installed, it downloads the official embeddable Python 3.12 from python.org into %LOCALAPPDATA%\Jirafa\python and checks its SHA-256 before using it. Delete that folder to remove it.

The free Classic skins from League Classic don't count. If Jirafa says the account has no skins, you're probably logged in with another account.

Jirafa isn't endorsed by Riot Games and doesn't reflect the views or opinions of Riot Games or anyone officially involved in producing or managing Riot Games properties. Riot Games, and all associated properties are trademarks or registered trademarks of Riot Games, Inc.
