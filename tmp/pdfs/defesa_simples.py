from pathlib import Path
from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib.pagesizes import A4
from reportlab.lib.enums import TA_JUSTIFY
styles=getSampleStyleSheet()
styles.add(ParagraphStyle(name='Texto',fontName='Helvetica',fontSize=11,leading=17,spaceAfter=14,alignment=TA_JUSTIFY))
parts=[
('À Prefeitura de Belo Horizonte<br/>Setor responsável pela análise da defesa de autuação','Texto'),
('DEFESA DA AUTUAÇÃO','Title'),
('<b>Auto de infração:</b> AH14899203<br/><b>Placa:</b> HNK4643<br/><b>Nome:</b> EDER ARTHUR ALVES DOS SANTOS<br/><b>CPF:</b> 162.600.536-22<br/><b>CNH:</b> 08615866780','Texto'),
('Venho pedir a revisão da autuação por avanço de sinal vermelho registrada em 02/10/2026, às 21h11, na Avenida Santa Terezinha, esquina com a Avenida Heráclito Mourão de Miranda.','Texto'),
('Pelo que me lembro, passei pelo sinal quando ele ainda estava amarelo. Ao olhar a imagem da autuação, fiquei em dúvida se o registro foi acionado pelo carro que estava atrás do meu veículo, sobre a faixa, e acabou sendo associado ao meu veículo. Não tenho como confirmar isso apenas pela foto que recebi, mas peço que essa possibilidade seja verificada.','Texto'),
('Por isso, peço que sejam analisadas as imagens completas e, caso exista, o vídeo da passagem. Gostaria que fosse conferido se o sinal já estava vermelho quando o meu carro passou pela linha de retenção e se o acionamento realmente corresponde ao meu veículo, e não ao carro que seguia atrás.','Texto'),
('Também peço acesso a esses registros para entender melhor o que aconteceu. Se a análise confirmar que passei no amarelo ou que houve erro na associação do registro ao meu carro, peço o cancelamento da autuação.','Texto'),
('Agradeço a atenção e peço que meu relato seja considerado na análise da defesa.','Texto'),
('16 de novembro de 2026.','Texto'),
]
story=[Paragraph(t,styles[s]) for t,s in parts]
story.append(Spacer(1,45))
story.append(Paragraph('<b>EDER ARTHUR ALVES DOS SANTOS</b><br/>Assinatura eletrônica pelo gov.br',styles['Texto']))
out=Path('output/pdf/Defesa_AH14899203_Eder_Arthur_Simples.pdf')
SimpleDocTemplate(str(out),pagesize=A4,leftMargin=55,rightMargin=55,topMargin=45,bottomMargin=45).build(story)
Path('output/pdf/Defesa_AH14899203_Eder_Arthur_Simples.txt').write_text('\n\n'.join(t.replace('<br/>','\n').replace('<b>','').replace('</b>','') for t,s in parts)+'\n\nEDER ARTHUR ALVES DOS SANTOS\nAssinatura eletrônica pelo gov.br',encoding='utf-8')

