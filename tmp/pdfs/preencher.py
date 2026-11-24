from pathlib import Path
p=Path('tmp/pdfs/criar_defesa.py')
s=p.read_text(encoding='utf-8')
start=s.index("p('Requerente:")
end=s.index("\np('1. Objeto",start)
s=s[:start]+"p('<b>Requerente:</b> EDER ARTHUR ALVES DOS SANTOS<br/><b>CPF:</b> 162.600.536-22 | <b>Registro CNH:</b> 08615866780<br/><b>Qualidade:</b> condutor do veículo, conforme relato apresentado')"+s[end:]
start=s.index("p('Termos em que")
end=s.index('\ndef footer',start)
s=s[:start]+"p('Termos em que pede deferimento.<br/>16 de novembro de 2026.')\nstory.append(Spacer(1,45))\np('<b>EDER ARTHUR ALVES DOS SANTOS</b><br/>CPF: 162.600.536-22<br/>Assinatura eletrônica pelo gov.br')\n"+s[end:]
s=s.replace("Defesa_AH14899203.pdf","Defesa_AH14899203_Eder_Arthur.pdf").replace("Defesa_AH14899203_editavel.txt","Defesa_AH14899203_Eder_Arthur_editavel.txt")
Path('tmp/pdfs/criar_defesa_preenchida.py').write_text(s,encoding='utf-8')
