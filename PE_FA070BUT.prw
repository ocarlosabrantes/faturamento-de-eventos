#INCLUDE "TOTVS.CH"

/*/{Protheus.doc} FA070BUT
O ponto de entrada FA070BUT permite incluir botoes customizados na rotina de baixas a receber.
https://tdn.totvs.com.br/pages/releaseview.action?pageId=901948168
Geracao do pedido de vendas para faturamento do evento
@author carlos.abrantes
@since 22/08/2026
/*/
User Function FA070BUT()
 
    AAdd(aRotina, {"@ Faturamento do Evento", "custom.gera.pedido.U_GeraPed()", 0, 9})
 
Return Nil
