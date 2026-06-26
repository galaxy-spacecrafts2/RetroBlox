import os
import re
import requests
from bs4 import BeautifulSoup
from urllib.parse import urljoin, urlparse

def extrair_e_limpar_roblox_completo(url_archive, nome_arquivo_saida="Default.aspx"):
    print(f"📥 Baixando página do Web Archive...")
    
    headers = {
        "User-Agent": "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36"
    }
    
    resposta = requests.get(url_archive, headers=headers)
    if resposta.status_code != 200:
        print(f"❌ Erro ao acessar a URL. Status: {resposta.status_code}")
        return

    soup = BeautifulSoup(resposta.text, 'html.parser')

    print("🧹 Limpando elementos do Web Archive...")
    
    for wm_element in soup.find_all(id=re.compile(r'wm-|wayback', flags=re.IGNORECASE)):
        wm_element.decompose()
    for wm_class in soup.find_all(class_=re.compile(r'wm-|wayback', flags=re.IGNORECASE)):
        wm_class.decompose()

    for script in soup.find_all('script'):
        if script.get('src') and 'analytics.js' in script['src']:
            script.decompose()
        elif script.string and '__wm' in script.string:
            script.decompose()

    for comment in soup.find_all(text=lambda text: isinstance(text, str) and ('BEGIN WAYBACK' in text or 'END WAYBACK' in text)):
        comment.extract()

    print("🖼️ Criando diretório de imagens e baixando mídia...")
    pasta_imagens = "images"
    if not os.path.exists(pasta_imagens):
        os.makedirs(pasta_imagens)

    regex_wayback = r"^https?://web\.archive\.org/web/\d+/"

    for img_tag in soup.find_all('img'):
        src_original = img_tag.get('src')
        if src_original:
            url_completa_imagem = urljoin(url_archive, src_original)
            nome_base_img = os.path.basename(urlparse(src_original).path)
            if not nome_base_img or '.' not in nome_base_img:
                nome_base_img = f"imagem_{hash(src_original)}.png"
            
            caminho_local_imagem = os.path.join(pasta_imagens, nome_base_img)
            
            try:
                img_res = requests.get(url_completa_imagem, headers=headers, timeout=10)
                if img_res.status_code == 200:
                    with open(caminho_local_imagem, 'wb') as img_file:
                        img_file.write(img_res.content)
                    img_tag['src'] = f"{pasta_imagens}/{nome_base_img}"
                else:
                    img_tag['src'] = re.sub(regex_wayback, "", src_original)
            except Exception as e:
                print(f"⚠️ Não foi possível baixar a imagem: {src_original}")
                img_tag['src'] = re.sub(regex_wayback, "", src_original)

    print("🔗 Corrigindo demais links e caminhos de arquivos (href/src)...")

    for tag in soup.find_all(href=True):
        link_original = tag['href']
        link_limpo = re.sub(regex_wayback, "", link_original)
        tag['href'] = link_limpo

    for tag in soup.find_all(src=True):
        if tag.name != 'img':
            src_original = tag['src']
            src_limpo = re.sub(regex_wayback, "", src_original)
            tag['src'] = src_limpo

    with open(nome_arquivo_saida, "w", encoding="utf-8") as arquivo:
        arquivo.write(str(soup))
        
    print(f"✅ Concluído! Arquivo salvo como: '{nome_arquivo_saida}'")
    print(f"📁 Imagens locais baixadas em: '/{pasta_imagens}'")

url_roblox_2010 = "https://web.archive.org/web/20100101000000*/roblox.com"

extrair_e_limpar_roblox_completo(url_roblox_2010, "Default.aspx")
