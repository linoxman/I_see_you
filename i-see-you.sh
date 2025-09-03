#!/bin/bash
# 
# Versão 0.2.5
##################################
# Script com objetivo de capturar imagens do ladrão caso o netbook
# seja roubado.
#
# Autor : José Carlos Colzani
# E-mail: jose.colzani@gmail.com
#
# Versão : 0.1.2 - Data: 01/03/2010
# Versão : 0.1.3 - Data: 02/03/2010
# Versão : 0.1.4 - Data: 23/07/2010
# Versão : 0.2.0 - Data: 18/05/2011
# Versão : 0.2.1 - Data: 22/05/2011
# Versão : 0.2.2 - Data: 27/06/2011
# Versão : 0.2.3 - Data: 29/05/2012
# Versão : 0.2.4 - Data: 28/07/2012
#
# Changelog - 0.1.0 -> 0.1.2 	: Foi adicionado a verificação de interfaces
#		0.1.2 -> 0.1.3	: Foram adicionados variáveis no script
#		0.1.3 -> 0.1.4	: Adicionada função de captura de tela para enviar junto com as fotos.	
#		0.1.4 -> 0.2.0	: Alteração no algoritmo de verificação da rede.
#		0.2.0 -> 0.2.1	: Alterado o FFMPEG pelo Streamer. Agora pega o usuário que esta logado no sistema
#		0.2.1 -> 0.2.2	: Alterado a forma de pegar a rota padrão, usando o comando ip, pois quando conectava em uma VPN
#				  		  falhava ao buscar a rota.
#		0.2.2 -> 0.2.3	: Adicionada a função de enviar o MAC capturado também no e-mail para que caso necessário,
#						  possa ser cadatrado.
#						  Alterado a forma de detectar o usuário, que é diferente do Ubuntu 10.04 para o 12.04.
#		0.2.3 -> 0.2.4	: Adicionado detecção da interface TUN quando esta da VPN, pois quando a VPN esta conectada,
#						  não é possível detectar o MAC do roteador.
#
#		0.2.4 -> 0.2.5	: Subtituido o método de detecção de IP pelo comando curl ifconfig.me
#
# Verifica se a interface TUN0 esta levantada e aborta caso esteja
##############################################################
if ip link show | grep tun0 1> /dev/null; then
	exit 1
fi
#################################################
# Verifica se existe o arquivo de configuração, #
# caso não exista, avisa e sai.					#
#################################################
if [ -f /etc/i-see-you.conf ]; then
	source /etc/i-see-you.conf
else
	echo "O arquivo "/etc/i-see-you.conf" não existe ou não foi configurado.
	Por favor, edite e salve o arquivo /etc/i-see-you.conf-NEW para /etc/i-see-you.conf"
	exit 1
fi

#########################################  
# Função que faz a captura da imagem,   #
# ip e outros dados e envia por e-mail. #
#########################################
CAP_ENV ()
{
	mkdir "$ARQ_TEMP"									
	cd "$ARQ_TEMP"
	chmod -R 777 "$ARQ_TEMP"
	#$STREAMER -o "$ARQ_TEMP"/foto00.jpeg 
	$STREAMER -q -r 1 -t 5 -o "$ARQ_TEMP"/foto00.jpeg 
	DISPLAY=:0 sudo -u "$USUARIO" "$SCROT" "$ARQ_TEMP"/tela.jpg
	$CURL ifconfig.me > "$ARQ_TEMP"/dados_ip.txt 2> /dev/null
	echo "$MAC_CAPTURADO" > "$ARQ_TEMP"/mac_capturado.txt
	tar cf /tmp/relatorio.tar "$ARQ_TEMP"
	echo -e "$MENSAGEM" | "$MAIL" -s "$SUBJECT" -a /tmp/relatorio.tar "$DESTINATARIO"
	rm -rf "$ARQ_TEMP" && rm -rf /tmp/relatorio.tar
}

##########################################################
# Verifica se há conexão fazendo uma requisição a algum, #
# serviço de internet, e caso não haja conexão, aborta.  #
##########################################################
if ! "$NMAP" -PN -sS "$ALVO" -p "$PORTA" --host-timeout 15000 | grep open; then
	exit 1
fi

##########################################################
# Captura rota padrão de onde esta conectado no momento. #
##########################################################
ROTA_PADRAO=$(/sbin/ip route show | grep default | /usr/bin/awk '{print $3}')

#################################
# Captura o MAC da rota padrão. #
#################################
MAC_CAPTURADO=$(/usr/sbin/arp -n | grep -e $ROTA_PADRAO\\b | /usr/bin/awk '{print $3}')

###########################################################
# Verifica se o MAC capturado é válido, comparando-o com, #
# os MACs permitidos.									  #
# Caso não seja, excuta a função CAP_ENV.				  #
###########################################################
for MAC in ${MACS_PERMITIDOS[@]}; do
    if [ "$MAC" = "$MAC_CAPTURADO" ]; then
        ROUBADO="0"
    fi
done
        
if [ "$ROUBADO" = "1" ]; then
        CAP_ENV
fi
