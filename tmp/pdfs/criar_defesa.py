from pathlib import Path
from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, PageBreak
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib.enums import TA_JUSTIFY
from reportlab.lib import colors
from reportlab.lib.pagesizes import A4
out=Path('output/pdf'); styles=getSampleStyleSheet()
styles.add(ParagraphStyle(name='BodyLegal',fontName='Helvetica',fontSize=10.5,leading=15,spaceAfter=9,alignment=TA_JUSTIFY))
styles.add(ParagraphStyle(name='HeadLegal',fontName='Helvetica-Bold',fontSize=11,leading=15,spaceBefore=10,spaceAfter=8))
story=[]; editable=[]
def p(t,style='BodyLegal'):
    story.append(Paragraph(t,styles[style])); editable.append(t.replace('<b>','').replace('</b>','').replace('<br/>','\n'))
p('À AUTORIDADE DE TRÂNSITO DO MUNICÍPIO DE BELO HORIZONTE<br/>Órgão autuador 241230 - Comissão de Avaliação da Defesa da Autuação','HeadLegal')
p('DEFESA DA AUTUAÇÃO<br/>AIT AH14899203 | Placa HNK4643','Title')
p('Requerente: ______________________________________________________<br/>CPF/CNPJ: ____________________ CNH/identidade: ____________________<br/>Qualidade (proprietário, condutor identificado ou procurador): ______________<br/>Endereço completo/CEP: ____________________________________________<br/>________________________________________________________________<br/>E-mail: __________________________ Telefone: _______________________')
p('1. Objeto e elementos disponíveis','HeadLegal')
p('O requerente apresenta defesa da autuação acima identificada, referente ao veículo VW/VOYAGE 1.0, por suposto avanço de sinal vermelho, enquadramento 605-03, em 02/10/2026, às 21:11:48, na Avenida Santa Terezinha, esquina com Avenida Heráclito Mourão de Miranda, sentido Santa Terezinha-Paquetá, Belo Horizonte/MG.')
p('A cópia do AIT examinada foi emitida em 16/11/2026 e contém imagem panorâmica e aproximação da placa. Não se confunde essa emissão da cópia com a expedição da notificação da autuação. A presente impugnação requer a verificação concreta da regularidade do procedimento e da prova técnica, sem presumir falha do equipamento ou negar a existência das fotografias.')
p('O requerente informa prazo de defesa até 19/11/2026 e relata ter transposto a retenção durante a fase amarela. Sua percepção é de que o veículo que seguia à frente, situado sobre a faixa, pode ter motivado o acionamento. Essa hipótese não é apresentada como conclusão técnica, mas como ponto específico a esclarecer pelos registros originais. A existência de foco vermelho na fotografia posterior não resolve, isoladamente, qual fase foi recebida pelo veículo na aproximação.')
p('2. Verificação da expedição da notificação','HeadLegal')
p('O art. 281, § 1º, II, do CTB determina o arquivamento quando a notificação da autuação não é expedida no prazo máximo de trinta dias. A cópia disponível não permite verificar esse requisito. Requer-se a juntada da notificação e da prova de sua expedição, identificando data e meio utilizado, inclusive os registros pertinentes se eletrônica. Constatada a inobservância do prazo, requer-se o arquivamento do auto.')
p('Requer-se também a identificação do prazo de defesa concedido na notificação, observando-se o art. 281-A do CTB. Se houver vício de comunicação que tenha impedido o exercício da defesa, requer-se o saneamento e a restituição da oportunidade de manifestação, conforme a irregularidade efetivamente apurada.')
story.append(PageBreak()); editable.append('\n---\n')
p('3. Passagem no amarelo e individualização do acionamento','HeadLegal')
p('Impugna-se a atribuição do avanço ao veículo HNK4643 diante do relato de passagem na fase amarela. Requer-se verificar qual veículo acionou o sensor, a faixa correspondente, a associação entre a imagem panorâmica e a aproximação da placa e a fase semafórica no instante relevante para a caracterização da conduta. Havendo sequência ou vídeo, solicita-se sua análise para distinguir o movimento do veículo do requerente daquele que seguia à frente.')
p('A imagem panorâmica mostra um foco luminoso vermelho e veículos na interseção; a outra imagem permite ler a placa HNK4643. Essas reproduções, porém, não permitem ao requerente conferir integralmente a associação do foco à aproximação fiscalizada, o acionamento dos sensores e o respeito ao retardo configurado. Solicita-se o exame desses elementos no registro original, sem afirmar que estejam ausentes do acervo administrativo.')
p('Os arts. 3º e 5º da Resolução CONTRAN nº 920/2022 tratam da conformidade e da identificação no registro. Os arts. 3º, 4º e 6º e o Anexo I da Portaria DENATRAN nº 16/2004 disciplinam o projeto do local e o retardo no registro de avanço. Requer-se a disponibilização:')
p('a) das imagens originais em resolução integral, dos metadados disponíveis e de eventual vídeo ou sequência do evento, se existente;<br/>b) do projeto tipo da aproximação, com identificação do foco, da retenção, da travessia e dos sensores;<br/>c) do valor e da justificativa do retardo vigente na data, com os registros técnicos disponíveis que permitam conferir sua observância no evento;<br/>d) da identificação do modelo e da unidade GBR321-1/BRI1321, BRI 7000, vinculando-a ao registro de conformidade aplicável na data.')
p('Não se exige aferição metrológica periódica própria de medidor de velocidade. O pedido visa conferir a regularidade do sistema não metrológico e a correspondência dos dados ao fato autuado. Se o exame revelar desconformidade relevante ou insuficiência para caracterizar a conduta, requer-se o arquivamento por inconsistência ou irregularidade, nos termos do art. 281, § 1º, I, do CTB.')
p('4. Pedidos','HeadLegal')
p('Requer: (i) o recebimento desta defesa, com verificação de sua tempestividade à vista da notificação efetiva; (ii) a juntada e o acesso aos elementos especificados; (iii) o arquivamento do AIT se os registros confirmarem passagem na fase amarela, atribuição indevida do evento ao veículo HNK4643, expedição intempestiva ou outra irregularidade que comprometa a autuação; (iv) subsidiariamente, a realização das diligências e a oportunidade de manifestação sobre documentos novos antes da decisão, para assegurar o contraditório e a ampla defesa; e (v) decisão motivada que enfrente os pontos suscitados e comunicação do resultado ao requerente.')
p('Termos em que pede deferimento.<br/>______________________________, ____ de ______________ de ______.<br/><br/>____________________________________________________<br/>Assinatura do requerente ou representante habilitado')
def footer(c,d):
    c.setStrokeColor(colors.HexColor('#CBD5E1')); c.line(48,42,A4[0]-48,42)
    c.setFont('Helvetica',8); c.drawString(48,29,'AIT AH14899203 | Defesa da autuação'); c.drawRightString(A4[0]-48,29,str(d.page))
SimpleDocTemplate(str(out/'Defesa_AH14899203.pdf'),pagesize=A4,rightMargin=48,leftMargin=48,topMargin=40,bottomMargin=54).build(story,onFirstPage=footer,onLaterPages=footer)
(out/'Defesa_AH14899203_editavel.txt').write_text('\n\n'.join(editable),encoding='utf-8')
