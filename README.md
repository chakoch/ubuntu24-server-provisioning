# Grupp1 - Automatisk Systemkonfiguration för Ubuntu 24.04

Detta projekt innehåller ett automatiseringsskript som konfigurerar ett helt nytt Ubuntu 24.04-system med användare, SSH, brandvägg, Docker och en anpassad systemd-tjänst.

---

## Förutsättningar

- **En färsk installation av Ubuntu 24.04 Server**
- **Root/sudo-åtkomst**
- **Internetanslutning** (för paketinstallationer)

---

## Installation och Körning

### 1. Klona repository

```bash
git clone
```

### 2. Gör scriptet körbart och kör det

```bash
chmod +x main.sh
sudo ./main.sh
```

**Observera:** Under körningen kommer du att bli ombedd att ange ett initialt lösenord för de nya användarna. Detta lösenord måste bytas av varje användare vid första inloggningen.

### 3. Vänta tills scriptet är klart

Scriptet kommer att:
- Skapa användare och grupper
- Installera och konfigurera SSH
- Installera och konfigurera brandvägg (firewalld)
- Installera Docker
- Bygga och starta en Docker-container med systemd-tjänst

Detta kan ta några minuter beroende på internetanslutning.

---

## Vad scriptet gör

### Användare & Grupper
- Skapar användare: 
- Skapar gruppen: `grupp1`
- Alla användare läggs till i `grupp1`
- Skapar delad katalog: `/opt/grupp1` (med SGID för automatisk grupparv)
- Ger alla användare sudo-rättigheter utan lösenordskrav
- Konfigurerar SSH-nycklar för varje användare

### System
- Uppdaterar alla systempaket till senaste version
- Installerar och konfigurerar SSH-server på port **2222**
- Aktiverar endast public key-autentisering (lösenordsinloggning avstängd)
- Installerar och konfigurerar firewalld
- Öppnar port 2222 (SSH) och 2002 (Docker-tjänst)
- Blockerar all annan inkommande trafik

### Docker
- Installerar Docker från officiella Docker-repos
- Lägger till alla användare i docker-gruppen
- Bygger en anpassad Docker-image (`myservice-image`)
- Skapar en systemd-tjänst som startar vid boot
- Tjänsten lyssnar på port 2002 och loggar all mottagen data till `/opt/myservice-data/data.log`

---

## Efter Installation

### Logga in via SSH

SSH-servern körs nu på **port 2222**. Logga in med:

```bash
ssh -p 2222 <användarnamn>@<server-ip>
```

Exempel:
```bash
ssh -p 2222 user@192.168.1.100
```

**Vid första inloggningen** måste varje användare byta sitt lösenord.

### Testa Docker-tjänsten

Docker-tjänsten lyssnar på port 2002. Testa den med:

```bash
echo "Hello from client" | nc <server-ip> 2002
```

Data sparas i: `/opt/myservice-data/data.log`

### Kontrollera tjänstens status

```bash
sudo systemctl status myservice.service
```

### Visa loggar

```bash
sudo cat /opt/myservice-data/data.log
```

---

## Projektstruktur

```
.
├── main.sh                      # Huvudskript som kör alla moduler
├── modules/
│   ├── users.sh                 # Skapar användare och grupper
│   ├── system.sh                # Konfigurerar SSH och brandvägg
│   └── docker.sh                # Installerar Docker och skapar tjänst
├── config/
│   └── ssh_public.sh            # SSH-publika nycklar för användare
├── files/
│   ├── listener.sh              # Bash-skript som lyssnar på port 2002
│   └── myservice.service        # systemd-tjänstfil
├── Dockerfile                   # Docker-image definition
└── README.md                    # Denna fil
```

---

## ShellCheck

Alla skript är validerade med ShellCheck och följer bästa praxis för Bash-skript.

För att köra ShellCheck själv:

```bash
shellcheck main.sh modules/*.sh files/listener.sh
```

---