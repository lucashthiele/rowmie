# Calendário em mão única: app → Apple Calendar

As Sessões do Plano são publicadas como eventos num calendário dedicado "Rowmie", mas a sincronização é só de ida: o app é a fonte da verdade, e mover ou apagar um evento pelo app Calendário **não** reagenda a Sessão. Escolhemos isso porque a sincronização bidirecional exige detectar mudanças externas e resolver conflitos (evento movido e Sessão editada ao mesmo tempo), um custo alto para um app de uso pessoal. Reagendar é feito no app, que então atualiza o evento.
