# Monetização: piloto da Sprint 5

Este documento descreve o que a versão 1.1.0 implementa da proposta de
monetização e como medir os resultados quando houver dados reais.

## O que está no app

### Banner do AdMob (piloto)

- Banner adaptativo fixo no rodapé das telas **Logs** e **Sobre**, só no
  aplicativo Android, acima da barra das abas.
- Não aparece na Telemetria, no Modo Painel, na tela Veículo, na comparação de
  sessões, nos termos nem na versão web.
- Some assim que uma gravação começa, inclusive se a pessoa voltar para Logs ou
  Sobre durante a gravação. O anúncio é descartado e só volta a ser pedido
  quando a gravação termina.
- Se o anúncio não carregar, o espaço do banner some e a tela fica como antes.
- Usa apenas os IDs de teste do Google. A configuração fica em
  `lib/services/anuncios_config.dart`:
  - `anunciosDoPilotoLigados`: liga ou desliga o banner de teste.
  - `anunciosReaisLigados`: anúncios reais. Fica `false` até a conta do AdMob,
    o consentimento e a política de privacidade estarem prontos.
  - `idBannerRealAndroid`: vazio até existir o bloco de anúncio real.
  - `usuarioPro`: sempre `false` nesta versão. Quem for Pro não faz nenhuma
    requisição de anúncio.
- O ID do app no `AndroidManifest.xml` é o ID de teste do Google
  (`ca-app-pub-3940256099942544~3347511713`).
- Consentimento: antes do primeiro anúncio, o app consulta a plataforma de
  mensagens de usuário do Google (UMP). Onde a lei exige, ela mostra o
  formulário de consentimento. Se a pessoa precisar rever a escolha, aparece o
  botão **Privacidade dos anúncios** em Sobre → Planos.

### Planos (proposta)

Sobre → Planos e a página de download mostram, só como informação:

| Plano | Situação | Condições |
| --- | --- | --- |
| Gratuito | Disponível | Todos os recursos atuais, com banner em Logs e Sobre no Android |
| Pro | Proposta | R$ 14,90/mês ou R$ 119,90/ano, teste de 7 dias, sem anúncios |
| Kit e equipes | Proposta | Módulo pronto e licenças para equipes |

Não existe checkout, assinatura, benefício pago nem cobrança nesta versão.
Comparação de sessões, exportação em Excel e os outros recursos atuais
continuam liberados para todos.

### Privacidade

- Sessões, logs, arquivos exportados e dados do veículo continuam só no
  aparelho. Nenhum deles é enviado ao AdMob nem a outro servidor.
- O SDK do Google coleta dados do aparelho para mostrar o banner (como o
  identificador de publicidade e o IP). Os termos de uso (seção 6) explicam
  isso, e a data dos termos mudou para que todos aceitem de novo.
- Não adicionar ferramentas de análise que leiam sessões ou sinais do veículo
  para medir as métricas abaixo.

## Como medir quando houver dados reais

As métricas vêm dos painéis do AdMob e da Google Play Console, sem ler nada
das sessões gravadas.

| Métrica | Fórmula | Onde buscar |
| --- | --- | --- |
| eCPM | receita dos anúncios ÷ impressões × 1.000 | Relatórios do AdMob, por bloco de anúncio e país |
| Conversão do teste | testes convertidos em assinatura paga ÷ testes iniciados na mesma coorte, contados depois do fim do teste | Play Console → Assinaturas |
| Conversão do gratuito | novos assinantes Pro ÷ usuários gratuitos ativos no período | Play Console + usuários ativos |
| ARPU | receita do mês (anúncios + assinaturas, na mesma moeda) ÷ usuários ativos no mês | AdMob + Play Console |

Cuidados:

- Converter a receita do AdMob (dólar) e das assinaturas (real) para a mesma
  moeda antes de somar no ARPU.
- Descontar a taxa da loja da receita das assinaturas.
- Comparar o eCPM só entre períodos e países parecidos, porque ele varia com o
  país e a época do ano.
- Os anúncios de teste não geram receita: as métricas só fazem sentido depois
  de ligar os anúncios reais.

## Para ligar os anúncios reais (depois da entrega)

1. Criar a conta no AdMob, cadastrar o app e criar o bloco de banner.
2. Trocar o ID do app no `AndroidManifest.xml` e preencher `idBannerRealAndroid`.
3. Configurar a mensagem de consentimento no AdMob (Privacidade e mensagens).
4. Publicar a política de privacidade e revisar os termos.
5. Mudar `anunciosReaisLigados` para `true` e testar com o aparelho registrado
   como dispositivo de teste no AdMob.

## Distribuição pelo site

- A [página de download](https://ederarthur.github.io/CARNalyzer/baixar/)
  começa a baixar o APK da última versão no Android
  (`releases/latest/download/carnalyzer.apk`) e mostra as notas da versão. No
  iPhone e no computador, ela leva à [versão web](https://ederarthur.github.io/CARNalyzer/).
- O `publicar_apk` cria a versão no GitHub Releases com o `carnalyzer.apk` e
  atualiza o site pelo workflow `web.yml`.
- No Android, o app confere se há versão nova ao abrir e ao voltar para a
  frente. Ele avisa por notificação (uma vez por versão) e no topo de Sobre e
  do menu inicial. No Wi-Fi, o APK já é baixado em segundo plano; o
  instalador do Android só abre quando a pessoa toca em **Atualizar agora**.
  Nos dados móveis, o download só começa com esse toque. Depois de instalar,
  a primeira abertura mostra as novidades da versão.

### Assinatura e dados locais

- Pacote: `com.example.carnalyzer`.
- Os APKs publicados são assinados com a chave de debug do computador que gera
  as versões (certificado `CN=Android Debug`, SHA-256
  `45:CA:79:4B:4D:1E:FF:D3:01:FF:A4:CA:50:98:6D:7B:A7:3C:02:8A:52:1A:D9:DC:7C:76:D8:BD:9E:75:E7:38`).
- A atualização mantém sessões, logs e configurações porque o pacote e a
  chave são os mesmos. Uma versão gerada em outro computador teria outra
  chave, e o Android só instalaria depois de desinstalar o app, apagando os
  dados locais. Por isso as versões devem continuar sendo geradas no mesmo
  computador, e o arquivo da chave deve ter um backup guardado fora do
  repositório.

### Aviso ao instalar

No Android, ao instalar o APK baixado pelo navegador, aparece:

> Android Security & Privacy. Can't verify app developer. Your device was
> unable to check if this app is from a verified developer.

O aviso vem do próprio Android (verificação de desenvolvedor), e não do
navegador nem do Play Protect. Dá para continuar em **Install anyway**. Ele
some quando o pacote for registrado por um desenvolvedor verificado no Android
Developer Console. Os passos que dependem do titular da conta estão no
roteiro de entrega da Sprint 5.
