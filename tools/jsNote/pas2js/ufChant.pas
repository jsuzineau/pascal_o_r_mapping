unit ufChant;

{$mode objfpc}

interface

uses
    uFrequence, uChants, uLecteur,
    JS, Web, Classes, SysUtils;

type
 { TfChant }

 TfChant
 =
  class
  //Gestion du cycle de vie
  public
    constructor Create( _Chants: TChants; _Lecteur: TLecteur);
  //Affichage du chant
  private
    Chants: TChants;
    Chant: TChant;
    Index_Courant: Integer;
    hTitre: TJSHTMLElement;
    function bPrecedentClick( _Event: TJSMouseEvent): Boolean;
    function bSuivantClick  ( _Event: TJSMouseEvent): Boolean;
  public
    procedure Affiche( _Index: Integer);
  //Voix
  private
    dVoix: TJSHTMLElement;
    bVoix: array of TJSHTMLButtonElement;
    function Cree_bVoix( _Index: Integer): TJSHTMLButtonElement;
    procedure Affiche_Voix;
  //Lecture
  private
    Lecteur: TLecteur;
    pEtat: TJSHTMLElement;
    iVoix: Integer;
    procedure Montre_Voix_jouee( _Index: Integer);
    procedure Joue_Voix( _Index: Integer; _Fin: TLecteur_Evenement);
    procedure Voix_Fin;
    procedure Lecteur_Erreur;
    function bStopClick( _Event: TJSMouseEvent): Boolean;
  public
    procedure Stop;
  //Tutti
  private
    bTutti: TJSHTMLButtonElement;
    procedure Tutti_Suivant;
    function bTuttiClick( _Event: TJSMouseEvent): Boolean;
  end;

function element_from_id( _id: String): TJSHTMLElement;
function button_from_id ( _id: String): TJSHTMLButtonElement;

implementation

function element_from_id( _id: String): TJSHTMLElement;
begin
     Result:= TJSHTMLElement( document.getElementById( _id));
end;

function button_from_id( _id: String): TJSHTMLButtonElement;
begin
     Result:= TJSHTMLButtonElement( document.getElementById( _id));
end;

{ TfChant }

constructor TfChant.Create( _Chants: TChants; _Lecteur: TLecteur);
begin
     inherited Create;
     Chants := _Chants;
     Lecteur:= _Lecteur;
     Lecteur.OnErreur:= @Lecteur_Erreur;
     Chant:= nil;
     iVoix:= -1;

     hTitre:= element_from_id( 'hTitre');
     dVoix := element_from_id( 'dVoix' );
     pEtat := element_from_id( 'pEtat' );
     bTutti:= button_from_id ( 'bTutti');

     bTutti                      .onclick:= @bTuttiClick;
     button_from_id( 'bStop'     ).onclick:= @bStopClick;
     button_from_id( 'bPrecedent').onclick:= @bPrecedentClick;
     button_from_id( 'bSuivant'  ).onclick:= @bSuivantClick;
end;

procedure TfChant.Affiche( _Index: Integer);
begin
     Stop;
          if _Index < 0             then _Index:= Chants.Count-1
     else if _Index >= Chants.Count then _Index:= 0;

     Index_Courant:= _Index;
     Chant:= Chants[ Index_Courant];
     hTitre.textContent:= Chant.Titre;
     Affiche_Voix;
end;

function TfChant.bPrecedentClick( _Event: TJSMouseEvent): Boolean;
begin
     Result:= True;
     Affiche( Index_Courant-1);
end;

function TfChant.bSuivantClick( _Event: TJSMouseEvent): Boolean;
begin
     Result:= True;
     Affiche( Index_Courant+1);
end;

function TfChant.Cree_bVoix( _Index: Integer): TJSHTMLButtonElement;
var
   Voix: TVoix;
   b: TJSHTMLButtonElement;
  procedure Ajoute( _Classe, _Texte: String);
  var
     e: TJSElement;
  begin
       e:= document.createElement( 'span');
       e.className  := _Classe;
       e.textContent:= _Texte;
       b.appendChild( e);
  end;
  function Click( _Event: TJSMouseEvent): Boolean;
  begin
       Result:= True;
       Joue_Voix( _Index, @Voix_Fin);
  end;
begin
     Voix:= Chant.Voix[ _Index];
     b:= TJSHTMLButtonElement( document.createElement( 'button'));
     b.className:= 'voix';
     Ajoute( 'pupitre', Voix.Libelle);
     Ajoute( 'note'   , Voix.Note   );
     if not Voix.dans_Tutti
     then
         Ajoute( 'muette', 'hors Tutti');
     b.onclick:= @Click;
     Result:= b;
end;

procedure TfChant.Affiche_Voix;
var
   i: Integer;
begin
     dVoix.textContent:= '';
     SetLength( bVoix, Length( Chant.Voix));
     for i:= 0 to High( bVoix)
     do
       begin
       bVoix[i]:= Cree_bVoix( i);
       dVoix.appendChild( bVoix[i]);
       end;
end;

procedure TfChant.Montre_Voix_jouee( _Index: Integer);
var
   i: Integer;
begin
     for i:= 0 to High( bVoix)
     do
       if i = _Index
       then
           bVoix[i].classList.add   ( 'jouee')
       else
           bVoix[i].classList.remove( 'jouee');
end;

procedure TfChant.Joue_Voix( _Index: Integer; _Fin: TLecteur_Evenement);
var
   Midi: Integer;
begin
     iVoix:= _Index;
     Midi:= Chant.Voix[ iVoix].Midi;
     Montre_Voix_jouee( iVoix);
     pEtat.textContent
     :=
        Note_Octave_Latine( Midi)+' · '+Note_Octave( Midi)
       +' · Midi '+IntToStr( Midi);
     Lecteur.Joue( Midi, _Fin);
end;

procedure TfChant.Voix_Fin;
begin
     Montre_Voix_jouee( -1);
end;

procedure TfChant.Lecteur_Erreur;
begin
     Montre_Voix_jouee( -1);
     pEtat.textContent:= 'Erreur : '+Lecteur.Erreur;
end;

procedure TfChant.Stop;
begin
     Lecteur.Stop;
     Montre_Voix_jouee( -1);
     pEtat.textContent:= '';
end;

function TfChant.bStopClick( _Event: TJSMouseEvent): Boolean;
begin
     Result:= True;
     Stop;
end;

procedure TfChant.Tutti_Suivant;
begin
     repeat
           Inc( iVoix);
     until (iVoix > High( Chant.Voix)) or Chant.Voix[ iVoix].dans_Tutti;

     if iVoix > High( Chant.Voix)
     then
         Montre_Voix_jouee( -1)
     else
         Joue_Voix( iVoix, @Tutti_Suivant);
end;

function TfChant.bTuttiClick( _Event: TJSMouseEvent): Boolean;
begin
     Result:= True;
     iVoix:= -1;
     Tutti_Suivant;
end;

end.
