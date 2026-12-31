program jsNote;

{$mode objfpc}

uses
    BrowserApp, JS, Classes, SysUtils, Web,
    uFrequence, uChants, uLecteur, ufChant, ufChants;

type
 { TjsNote }

 TjsNote
 =
  class( TBrowserApplication)
  //Exécution
  private
    fChants: TfChants;
    procedure Installe_hors_ligne;
  protected
    procedure DoRun; override;
  end;

//En développement (localhost) le service worker servirait d'anciennes versions
//depuis son cache: on ne l'active alors que si l'adresse se termine par ?sw
procedure TjsNote.Installe_hors_ligne;
begin
     if ('localhost' = window.location.hostname) and ('?sw' <> window.location.search)
     then
         exit;
     RegisterServiceWorker( 'ServiceWorker.js');
end;

procedure TjsNote.DoRun;
begin
     Installe_hors_ligne;
     fChants:= TfChants.Create;
     fChants.Execute;
end;

var
   Application: TjsNote;
begin
     Application:= TjsNote.Create( nil);
     Application.Initialize;
     Application.Run;
end.
