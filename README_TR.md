<p align="center">
  <img src="./assets/kariyer-net-logo.png" alt="kariyer.net" width="320" />
</p>

<h1 align="center">Google Key Guard</h1>

<p align="center">
  Açıkta kalan Google API key'leri ve istenmeyen Gemini erişimi için terminal odaklı doğrulama aracı.
</p>

<p align="center">
  <strong>Powered by Kariyer.net Security Team</strong>
</p>

<p align="center">
  <img alt="bash" src="https://img.shields.io/badge/Bash-3.2%2B-111827?style=for-the-badge&logo=gnu-bash&logoColor=white" />
  <img alt="security" src="https://img.shields.io/badge/Security-Validation-5B21B6?style=for-the-badge" />
  <img alt="cli" src="https://img.shields.io/badge/Interface-CLI-0F766E?style=for-the-badge" />
  <img alt="scope" src="https://img.shields.io/badge/Use-Authorized%20Testing-C2410C?style=for-the-badge" />
  <a href="https://github.com/kariyertech/MoleHealScanner">
    <img alt="MoleHealScanner" src="https://img.shields.io/badge/Discovery-MoleHealScanner-6D28D9?style=for-the-badge&logo=github&logoColor=white" />
  </a>
  <a href="./README.md">
    <img alt="English Documentation" src="https://img.shields.io/badge/EN-English%20Documentation-2563EB?style=for-the-badge&logo=markdown&logoColor=white" />
  </a>
</p>

<p align="center">
  <a href="#hızlı-başlangıç"><strong>Hızlı Başlangıç</strong></a> ·
  <a href="#komut-yüzeyi"><strong>Komut Yüzeyi</strong></a> ·
  <a href="#komut-örnekleri"><strong>Komut Örnekleri</strong></a>
</p>

---

## Neden Var

`google_key_guard.sh`, şu soruya hızlı ve güvenilir bir cevap vermek için var:

> Görünen bir Google API key gerçekten Gemini endpoint'lerine erişebiliyor mu, metadata listeleyebiliyor mu veya canlı model isteği tamamlayabiliyor mu?

Bu araç, iç güvenlik incelemelerinde düşük sürtünmeli bir triage akışı sunar. Amaç, “bu key görünür” noktasından “bu key gerçekten riskli” noktasına standart bir CLI süreciyle geçmektir.

---

## Keşif Akışı

Bu workflow içindeki ilk repository seviyesi keşif,
[MoleHealScanner](https://github.com/kariyertech/MoleHealScanner) ile yapıldı. MoleHealScanner, codebase içinde hassas veri desenlerini taramak için kullanılan kariyertech güvenlik aracıdır.

Birlikte kullanıldığında akış nettir:

| Araç | Rol |
| --- | --- |
| [MoleHealScanner](https://github.com/kariyertech/MoleHealScanner) | Repo ölçeğinde aday secret'ları ve açıkta kalan credential pattern'lerini bulur. |
| `google_key_guard.sh` | Görünen bir Google API key'in Gemini endpoint'lerine gerçekten erişip erişmediğini ve bulgunun gerçek etkiye dönüşüp dönüşmediğini doğrular. |

Bu eşleşme, geniş ölçekli keşiften hedefli etki doğrulamasına hızlı geçmek için özellikle etkilidir.

---

## Komut Yüzeyi

<table>
  <tr>
    <td width="50%" valign="top">
      <h3>keşif</h3>
      <p>Repo ölçeğinde keşif için <a href="https://github.com/kariyertech/MoleHealScanner">MoleHealScanner</a> kullanılır; doğrulama öncesinde aday Google API key'lerini ve diğer hassas pattern'leri görünür kılar.</p>
    </td>
    <td width="50%" valign="top">
      <h3>audit</h3>
      <p><code>models</code>, <code>files</code> ve <code>cachedContents</code> endpoint'lerine düşük etkili metadata kontrolleri atarak maruziyet ve riski sınıflandırır.</p>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>inspect</h3>
      <p><code>files</code> ve <code>cachedContents</code> metadata'sını listeler, ardından ilk kaydı detay görünümü için açar.</p>
    </td>
    <td width="50%" valign="top">
      <h3>chat</h3>
      <p>Açık onaylı senaryolarda kontrollü <code>generateContent</code> doğrulaması çalıştırır.</p>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>doctor</h3>
      <p>Yerel çalışma ortamını <code>bash</code>, <code>curl</code>, <code>jq</code> ve <code>rg</code> gibi bağımlılıklar açısından kontrol eder.</p>
    </td>
    <td width="50%" valign="top">
      <h3>help</h3>
      <p>Desteklenen flag'leri, kullanım biçimlerini ve örnekleri içeren kısa referans çıktısı verir.</p>
    </td>
  </tr>
</table>

---

## Hızlı Başlangıç

```bash
chmod +x ./google_key_guard.sh
./google_key_guard.sh doctor
./google_key_guard.sh audit AIza...
./google_key_guard.sh inspect AIza...
```

### Önerilen Akış

1. Kaynak kod içindeki secret ve aday Google API key'lerini bulmak için [MoleHealScanner](https://github.com/kariyertech/MoleHealScanner) çalıştır.
2. Gemini ile ilgili metadata endpoint'leri erişilebilir mi görmek için `audit` çalıştır.
3. `files` veya `cachedContents` sonucu `allowed` ise `inspect` çalıştır.
4. Canlı `generateContent` kanıtı gerekiyorsa en son `chat` çalıştır.

---

## Komut Örnekleri

### Tek bir key'i doğrula

```bash
./google_key_guard.sh audit AIza...
```

### Key listesini toplu doğrula

```bash
./google_key_guard.sh audit -f keys.txt -v
```

### Pozitif audit sonrası metadata incele

```bash
./google_key_guard.sh inspect -n 5 AIza...
```

### Kontrollü canlı prompt çalıştır

```bash
./google_key_guard.sh chat AIza... "Merhaba, kendini kisaca tanit."
```

---

## PoC Akışı

Aşağıdaki ekran görüntülerinin tamamı public paylaşım için sanitize edilmiştir. Gerçek API key, tenant bilgisi veya production secret içermez.

### 1. Audit ile Gemini erişimini doğrulama

<p>
  <img src="./src/poc1.png" alt="Audit çıktısı" width="100%" />
</p>

Bu aşama ilk operasyonel soruyu cevaplar: görünen Google API key sadece exposed mı, yoksa Gemini endpoint'leri için gerçekten kullanılabiliyor mu?

- `models = allowed` sonucu key'in Gemini metadata'sına erişebildiğini gösterir.
- `files = allowed` ve `cachedContents = allowed` sonucu bulgunun etkisini anlamlı biçimde artırır.
- `risk = critical` sonucu triage kararını görünür hale getirir.

### 2. Inspect ile metadata görünürlüğünü netleştirme

<p>
  <img src="./src/poc2.png" alt="Inspect çıktısı" width="100%" />
</p>

Bu adım bilinçli olarak metadata odaklıdır.

- `inspect`, varsa `files` ve `cachedContents` kayıtlarını listeler.
- Kayıt olmasa bile route erişimi ve metadata enumeration kabiliyeti görünür hale gelir.
- Varsayılan akış dosya byte'larını indirmez ve cache gövdelerini açmaz.

### 3. Chat ile canlı etki doğrulaması

<p>
  <img src="./src/poc3.png" alt="Chat çıktısı" width="100%" />
</p>

Bu adım uçtan uca en güçlü doğrulamadır.

- `chat`, aynı key ile gerçek bir `generateContent` isteğinin tamamlanabildiğini gösterir.
- Bu aşamada bulgu teorik maruziyetten, canlı kötüye kullanım potansiyeline geçmiş olur.
- Bu yüzden sadece onaylı PoC senaryolarında kullanılmalıdır.

---

## Çıktı Anlamları

| Etiket | Anlamı |
| --- | --- |
| `allowed` | Endpoint key'i kabul etti ve veri döndürdü. |
| `blocked` | Servis veya method bu key ile kullanılamıyor. |
| `restricted` | App veya referrer kısıtları doğrudan kullanımı engelliyor. |
| `critical` | `files` veya `cachedContents` erişilebilir; etki seviyesi ciddi ölçüde artar. |
| `high` | `models` erişilebilir, ancak artifact endpoint'leri açık olmayabilir. |
| `low` | Anlamlı bir Gemini maruziyeti tespit edilmedi. |

<p align="center">
  Kariyer.net mühendislik ortamında pratik güvenlik doğrulaması için üretildi.
</p>

---

## Etik Kullanım

Bu repository yalnızca yetkili güvenlik doğrulaması, iç PoC çalışmaları ve savunma amaçlı testler için sağlanmaktadır.

- Tüm doğrulama faaliyetleri açıkça onaylanmış kapsam içinde yürütülmelidir.
- Canlı test, etki doğrulaması ve sonrasındaki aksiyonların sorumluluğu aracı çalıştıran kişidedir.
- Bu proje, sahip olmadığınız veya değerlendirme izniniz bulunmayan sistemlerde yetkisiz erişim, sömürü, kesinti veya test amacıyla kullanılamaz.
- Bulgular public paylaşılmadan önce gerçek API key'ler, tenant bilgileri ve diğer hassas veriler temizlenmelidir.
- Bir key'in Gemini erişimi verdiği doğrulanırsa doğru sonraki adım remediation'dır: rotate, restrict, separate ve retest.

Özetle: bu araç PoC odaklı bir güvenlik doğrulama aracıdır. Sorumlu, yasal ve yalnızca açıkça yetkili olduğunuz ortamlarda kullanılmalıdır.
