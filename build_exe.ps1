$htmlBytes = [System.IO.File]::ReadAllBytes("index.html")
$htmlBase64 = [Convert]::ToBase64String($htmlBytes)

$csCode = @"
using System;
using System.Net;
using System.Text;
using System.Diagnostics;
using System.Threading;
using System.Runtime.InteropServices;

namespace PainelRT
{
    class Program
    {
        [DllImport("kernel32.dll")]
        static extern IntPtr GetConsoleWindow();

        [DllImport("user32.dll")]
        static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);

        const int SW_HIDE = 0;
        const int SW_SHOW = 5;

        static void Main(string[] args)
        {
            // Oculta a janela do console para parecer um aplicativo nativo silencioso
            // ShowWindow(GetConsoleWindow(), SW_HIDE);
            
            Console.Title = "Painel RT 2.0 - Servidor Local";
            Console.WriteLine("Iniciando o Painel RT 2.0...");

            int port = 8080;
            HttpListener listener = null;
            string url = "";

            // Tenta encontrar uma porta livre
            for (int p = 8080; p < 8090; p++)
            {
                try {
                    listener = new HttpListener();
                    url = "http://localhost:" + p + "/";
                    listener.Prefixes.Add(url);
                    listener.Start();
                    port = p;
                    break;
                } catch {
                    listener = null;
                }
            }

            if (listener == null) {
                Console.WriteLine("Erro: Nenhuma porta local disponivel.");
                Console.ReadLine();
                return;
            }
            
            Console.WriteLine("Servidor rodando em: " + url);
            Console.WriteLine("O seu navegador padrão foi aberto. Para encerrar o aplicativo, feche esta janela.");

            // Abre o navegador padrão
            Process.Start(new ProcessStartInfo("cmd", "/c start " + url) { CreateNoWindow = true });

            string b64 = "$htmlBase64";
            byte[] htmlBytes = Convert.FromBase64String(b64);

            while (listener.IsListening)
            {
                try {
                    HttpListenerContext context = listener.GetContext();
                    HttpListenerResponse response = context.Response;
                    
                    response.ContentType = "text/html; charset=utf-8";
                    response.ContentLength64 = htmlBytes.Length;
                    
                    System.IO.Stream output = response.OutputStream;
                    output.Write(htmlBytes, 0, htmlBytes.Length);
                    output.Close();
                } catch { }
            }
        }
    }
}
"@

Set-Content -Path "Program.cs" -Value $csCode -Encoding UTF8

$csc = "$env:windir\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
& $csc /out:PainelGerencial_RT.exe /target:exe /nologo Program.cs

if ($LASTEXITCODE -eq 0) {
    Remove-Item "Program.cs"
    Write-Host "Executável gerado com sucesso: PainelGerencial_RT.exe"
    
    # Copia para a Área de Trabalho do Usuário
    $desktopPath = [Environment]::GetFolderPath("Desktop")
    Copy-Item -Path "PainelGerencial_RT.exe" -Destination "$desktopPath\PainelGerencial_RT.exe" -Force
    Write-Host "Executável copiado para a Área de Trabalho: $desktopPath\PainelGerencial_RT.exe"
} else {
    Write-Host "Falha ao compilar."
}
