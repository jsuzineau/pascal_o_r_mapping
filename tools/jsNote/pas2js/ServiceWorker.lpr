program ServiceWorker;

{$mode objfpc}

uses
    ServiceWorkerApp, JS, weborworker, webworker, Types, Classes, SysUtils;

const
     //A changer à chaque mise en ligne, sinon les téléphones gardent l'ancienne version
     Version='2026-12-31.1';
     //Le cache est commun à toutes les applications du même site: ne toucher qu'aux nôtres
     Prefixe='jsNote-';
     Midi_Min=38;
     Midi_Max=84;
     Midi_Absent=44;//sol#1 n'existe pas dans les sons d'origine

type
 { TjsNote_ServiceWorker }

 TjsNote_ServiceWorker
 =
  class( TServiceWorkerApplication)
  //Gestion du cycle de vie
  public
    constructor Create( _Owner: TComponent); override;
  //Fichiers à garder hors ligne
  private
    procedure Ajoute( _URL: String);
    procedure Ajoute_Sons( _Diapason: String);
    function Remplit_Cache: JSValue; async;
  protected
    procedure Install( _Event: TJSExtendableEvent); override;
  //Suppression des anciennes versions
  protected
    function DeleteOldCaches: JSValue; async; override;
  end;

constructor TjsNote_ServiceWorker.Create( _Owner: TComponent);
begin
     inherited Create( _Owner);
     FCacheName:= Prefixe+Version;
     FallbackURL:= 'index.html';
     Ajoute( './'                    );
     Ajoute( 'index.html'            );
     Ajoute( 'jsNote.css'            );
     Ajoute( 'jsNote.js'             );
     Ajoute( 'manifest.json'         );
     Ajoute( 'chants.json'           );
     Ajoute( 'icones/icone-180.png'  );
     Ajoute( 'icones/icone-192.png'  );
     Ajoute( 'icones/icone-512.png'  );
     Ajoute_Sons( '440');
     Ajoute_Sons( '432');
end;

procedure TjsNote_ServiceWorker.Ajoute( _URL: String);
begin
     SetLength( FResources, Length( FResources)+1);
     FResources[ High( FResources)]:= _URL;
end;

procedure TjsNote_ServiceWorker.Ajoute_Sons( _Diapason: String);
var
   Midi: Integer;
begin
     for Midi:= Midi_Min to Midi_Max
     do
       if Midi <> Midi_Absent
       then
           Ajoute( 'notes/'+_Diapason+'/'+IntToStr( Midi)+'.mp3');
end;

function TjsNote_ServiceWorker.Remplit_Cache: JSValue; async;
var
   Cache: TJSCache;
   Requetes: TJSValueDynArray;
   i: Integer;
begin
     SetLength( Requetes, Length( FResources));
     for i:= 0 to High( FResources)
     do
       //reload: ne pas reprendre une ancienne version dans le cache HTTP
       Requetes[i]:= TJSRequest.new( FResources[i], new( ['cache', 'reload']));
     Cache:= await( TJSCache, self_.caches.open( CacheName));
     await( JSValue, Cache.addAll( Requetes));
     await( JSValue, self_.skipWaiting);
     Result:= True;
end;

procedure TjsNote_ServiceWorker.Install( _Event: TJSExtendableEvent);
begin
     _Event.waitUntil( Remplit_Cache);
end;

function TjsNote_ServiceWorker.DeleteOldCaches: JSValue; async;
var
   Noms: TJSArray;
   i: Integer;
   Nom: String;
begin
     Noms:= await( TJSArray, self_.caches.keys);
     for i:= 0 to Noms.Length-1
     do
       begin
       Nom:= String( Noms[i]);
       if (1 = Pos( Prefixe, Nom)) and (Nom <> CacheName)
       then
           await( Boolean, self_.caches.delete( Nom));
       end;
     Result:= True;
end;

var
   Application: TjsNote_ServiceWorker;
begin
     Application:= TjsNote_ServiceWorker.Create( nil);
     Application.Run;
end.
