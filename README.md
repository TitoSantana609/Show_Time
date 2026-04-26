# Show_Time
This is a simple bash script to find directories
A Bash script for web directory and content enumeration that runs dirb and gobuster in sequence against a target IP or hostname. Built for use in CTF labs, OSCP practice, and penetration testing engagements.
Features

Runs both dirb and gobuster back-to-back with a single command
Auto-detects directory-list-2.3-medium.txt from SecLists across common install paths
Live progress bar per tool showing percentage, hit count, and elapsed time
Interactive prompts for output directory and file naming (bypassed with flags for scripting)
Overwrite protection — warns before clobbering existing output files
HTTPS support, custom port, and custom wordlist options
Color-coded terminal output with a final hit count summary


Requirements

OS: Linux (Kali recommended)
Tools:

dirb — sudo apt install dirb
gobuster — sudo apt install gobuster
seclists — sudo apt install seclists



SecLists is expected to contain:
Discovery/Web-Content/directory-list-2.3-medium.txt
The script searches the following paths automatically (case-insensitive fallback via find):

/usr/share/seclists/
/usr/share/SecLists/
/opt/seclists/ and /opt/SecLists/
~/seclists/ and ~/SecLists/


Installation
bashgit clone https://github.com/TitoSantana609/recon.sh.git
cd recon.sh
chmod +x recon.sh

Usage
./recon.sh <IP_ADDRESS> [OPTIONS]
Options
FlagLong formDescription-p PORT--port PORTTarget port (default: 80)-s--sslUse HTTPS instead of HTTP-w PATH--wordlist PATHPath to a custom wordlist-o DIR--output DIROutput directory (skips interactive prompt)-n NAME--name NAMEBase name for output files (skips interactive prompt)-h--helpShow help and exit

Examples
Basic scan (interactive prompts for output):
bash./recon.sh 10.10.10.10
Custom port and HTTPS:
bash./recon.sh 10.10.10.10 -p 8443 -s
Non-interactive — skip all prompts:
bash./recon.sh 10.10.10.10 -o ~/labs/OSCP/results -n box1
Custom wordlist:
bash./recon.sh 10.10.10.10 -w /usr/share/wordlists/dirbuster/directory-list-2.3-small.txt

Output
When run interactively, the script prompts you for:

Output directory — where to save results (default: ./recon_output)
File base name — prefix for output files (default: <IP>_<timestamp>)

Output files are saved as:
<output_dir>/dirb_<name>.txt
<output_dir>/gobuster_<name>.txt
Both tools' full output is captured to their respective files. A summary of total hits is printed at the end.

Progress Bar
Each tool displays a live progress bar while running:
  dirb       [████████████████░░░░░░░░░░░░░░░░░░░░░░░░] 40%  hits: 5     elapsed: 61s
Progress is calculated by counting lines of tool output against the total wordlist line count.

Disclaimer
This tool is intended for use on systems you own or have explicit written permission to test. Unauthorized scanning is illegal. The author assumes no liability for misuse.
