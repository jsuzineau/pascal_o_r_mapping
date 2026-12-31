unit uLecteur;

{$mode objfpc}

interface

uses
    JS, Web, webaudio, Classes, SysUtils;

type
 TLecteur_Evenement= procedure of object;

 { TLecteur }

 TLecteur
 =
  class
  //Gestion du cycle de vie
  public
    constructor Create;
  //Contexte audio
  private
    ctx: TJSAudioContext;
    procedure Assure_Contexte;
  //Sons
  private
    Sons: TJSObject; //cache des sons décodés, clé = URL
    function Son_from_URL( _URL: String): TJSAudioBuffer; async;
  public
    Diapason: String; //440 ou 432
  //Lecture
  private
    Source: TJSAudioBufferSourceNode;
    Numero: Integer; //identifie la dernière demande, les précédentes sont périmées
    procedure Demarre( _Son: TJSAudioBuffer; _Numero: Integer; _Fin: TLecteur_Evenement);
  public
    procedure Joue( _Midi: Integer; _Fin: TLecteur_Evenement); async;
    procedure Stop;
  //Erreur
  public
    Erreur: String;
    OnErreur: TLecteur_Evenement;
  end;

implementation

{ TLecteur }

constructor TLecteur.Create;
begin
     inherited Create;
     ctx     := nil;
     Source  := nil;
     OnErreur:= nil;
     Numero  := 0;
     Erreur  := '';
     Diapason:= '440';
     Sons    := TJSObject.new;
end;

//A appeler directement depuis un clic:
//iOS n'autorise le son qu'en réponse à un geste de l'utilisateur
procedure TLecteur.Assure_Contexte;
var
   audioSession: TJSObject;
begin
     if nil = ctx
     then
         begin
         //sur iPhone, évite que le mode silencieux coupe le son
         audioSession:= TJSObject( TJSObject( window.navigator)['audioSession']);
         if Assigned( audioSession)
         then
             audioSession['type']:= 'playback';
         ctx:= TJSAudioContext.new;
         end;
     //sur iOS l'état peut aussi être 'interrupted' (appel téléphonique...)
     if 'running' <> ctx.state
     then
         ctx.resume;
end;

function TLecteur.Son_from_URL( _URL: String): TJSAudioBuffer; async;
var
   Reponse: TJSResponse;
   Donnees: TJSArrayBuffer;
begin
     if Sons.hasOwnProperty( _URL)
     then
         exit( TJSAudioBuffer( Sons[ _URL]));

     Reponse:= await( window.fetch( _URL));
     if not Reponse.ok
     then
         raise Exception.Create( 'son introuvable: '+_URL);
     Donnees:= await( TJSArrayBuffer, Reponse.arrayBuffer);
     Result := await( TJSAudioBuffer, ctx.decodeAudioData( Donnees));
     Sons[ _URL]:= Result;
end;

procedure TLecteur.Demarre( _Son: TJSAudioBuffer; _Numero: Integer; _Fin: TLecteur_Evenement);
  function Termine( _Event: TEventListenerEvent): Boolean;
  begin
       Result:= True;
       if _Numero <> Numero then exit;
       Source:= nil;
       if Assigned( _Fin)
       then
           _Fin();
  end;
begin
     Source:= ctx.createBufferSource;
     Source.buffer:= _Son;
     Source.connect( ctx.destination);
     Source.onended:= @Termine;
     Source.start;
end;

procedure TLecteur.Joue( _Midi: Integer; _Fin: TLecteur_Evenement); async;
var
   Mon_Numero: Integer;
   Son: TJSAudioBuffer;
begin
     Stop;
     Mon_Numero:= Numero;
     try
        Assure_Contexte;
        Son:= await( Son_from_URL( 'notes/'+Diapason+'/'+IntToStr( _Midi)+'.mp3'));
        if Mon_Numero = Numero
        then
            Demarre( Son, Mon_Numero, _Fin);
     except
           on E: Exception do Erreur:= E.Message;
           else               Erreur:= 'lecture du son impossible';
           end;
     if ('' <> Erreur) and (Mon_Numero = Numero) and Assigned( OnErreur)
     then
         OnErreur();
end;

procedure TLecteur.Stop;
begin
     Inc( Numero);
     Erreur:= '';
     if nil = Source then exit;

     Source.stop;
     Source:= nil;
end;

end.
