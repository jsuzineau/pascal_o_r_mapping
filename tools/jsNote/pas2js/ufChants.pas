unit ufChants;

{$mode objfpc}

interface

uses
    uChants, uLecteur, ufChant,
    JS, Web, Classes, SysUtils;

type
 { TfChants }

 TfChants
 =
  class
  //Gestion du cycle de vie
  public
    constructor Create;
    procedure Execute; async;
  //Liste
  private
    Chants: TChants;
    ulChants: TJSHTMLElement;
    function Cree_Ligne( _Index: Integer): TJSElement;
    procedure Affiche_Liste;
  //Tri
  private
    bID   : TJSHTMLButtonElement;
    bTitre: TJSHTMLButtonElement;
    procedure Trie( _par_Titre: Boolean);
    function bIDClick   ( _Event: TJSMouseEvent): Boolean;
    function bTitreClick( _Event: TJSMouseEvent): Boolean;
  //Chant
  private
    fChant: TfChant;
    Defilement: NativeInt; //position dans la liste, à retrouver au retour
    procedure Montre_Chant( _Index: Integer);
    function bRetourClick( _Event: TJSMouseEvent): Boolean;
  //Diapason
  private
    Lecteur: TLecteur;
    b440: TJSHTMLButtonElement;
    b432: TJSHTMLButtonElement;
    procedure Set_Diapason( _Diapason: String);
    function b440Click( _Event: TJSMouseEvent): Boolean;
    function b432Click( _Event: TJSMouseEvent): Boolean;
  end;

implementation

const
     Cle_Diapason ='jsNote.Diapason';
     Cle_Tri_Titre='jsNote.Tri_Titre';

//localStorage peut être refusé par le navigateur: on se passe alors de mémoire
function Option_Lit( _Cle: String): String;
var
   Valeur: JSValue;
begin
     Result:= '';
     try
        Valeur:= window.localStorage.getItem( _Cle);
        if isString( Valeur)
        then
            Result:= String( Valeur);
     except
           console.log( 'localStorage indisponible');
           end;
end;

procedure Option_Ecrit( _Cle, _Valeur: String);
begin
     try
        window.localStorage.setItem( _Cle, _Valeur);
     except
           console.log( 'localStorage indisponible');
           end;
end;

procedure Set_Enfonce( _b: TJSHTMLButtonElement; _Enfonce: Boolean);
begin
     if _Enfonce
     then
         _b.setAttribute( 'aria-pressed', 'true' )
     else
         _b.setAttribute( 'aria-pressed', 'false');
end;

{ TfChants }

constructor TfChants.Create;
begin
     inherited Create;
     Chants := TChants .Create;
     Lecteur:= TLecteur.Create;
     fChant := TfChant .Create( Chants, Lecteur);

     ulChants:= element_from_id( 'ulChants');
     bID     := button_from_id ( 'bID'     );
     bTitre  := button_from_id ( 'bTitre'  );
     b440    := button_from_id ( 'b440'    );
     b432    := button_from_id ( 'b432'    );

     bID   .onclick:= @bIDClick;
     bTitre.onclick:= @bTitreClick;
     b440  .onclick:= @b440Click;
     b432  .onclick:= @b432Click;
     button_from_id( 'bRetour').onclick:= @bRetourClick;
end;

procedure TfChants.Execute; async;
begin
     if '432' = Option_Lit( Cle_Diapason)
     then
         Set_Diapason( '432')
     else
         Set_Diapason( '440');
     try
        await( Chants.Charge( 'chants.json'));
        Trie( '1' = Option_Lit( Cle_Tri_Titre));
     except
           ulChants.textContent:= 'Impossible de charger la liste des chants.';
           end;
end;

function TfChants.Cree_Ligne( _Index: Integer): TJSElement;
var
   b: TJSHTMLButtonElement;
  function Click( _Event: TJSMouseEvent): Boolean;
  begin
       Result:= True;
       Montre_Chant( _Index);
  end;
begin
     b:= TJSHTMLButtonElement( document.createElement( 'button'));
     b.textContent:= Chants[ _Index].Titre;
     b.onclick:= @Click;
     Result:= document.createElement( 'li');
     Result.appendChild( b);
end;

procedure TfChants.Affiche_Liste;
var
   i: Integer;
begin
     ulChants.textContent:= '';
     for i:= 0 to Chants.Count-1
     do
       ulChants.appendChild( Cree_Ligne( i));
end;

procedure TfChants.Trie( _par_Titre: Boolean);
begin
     if _par_Titre
     then
         begin
         Chants.Trie_par_Titre;
         Option_Ecrit( Cle_Tri_Titre, '1');
         end
     else
         begin
         Chants.Trie_par_id;
         Option_Ecrit( Cle_Tri_Titre, '0');
         end;
     Set_Enfonce( bID   , not _par_Titre);
     Set_Enfonce( bTitre,     _par_Titre);
     Affiche_Liste;
end;

function TfChants.bIDClick( _Event: TJSMouseEvent): Boolean;
begin
     Result:= True;
     Trie( False);
end;

function TfChants.bTitreClick( _Event: TJSMouseEvent): Boolean;
begin
     Result:= True;
     Trie( True);
end;

procedure TfChants.Montre_Chant( _Index: Integer);
begin
     Defilement:= Trunc( window.scrollY);
     fChant.Affiche( _Index);
     document.body.className:= 'chant';
     window.scrollTo( 0, 0);
end;

function TfChants.bRetourClick( _Event: TJSMouseEvent): Boolean;
begin
     Result:= True;
     fChant.Stop;
     document.body.className:= 'liste';
     window.scrollTo( 0, Defilement);
end;

procedure TfChants.Set_Diapason( _Diapason: String);
begin
     fChant.Stop;
     Lecteur.Diapason:= _Diapason;
     Option_Ecrit( Cle_Diapason, _Diapason);
     Set_Enfonce( b440, '440' = _Diapason);
     Set_Enfonce( b432, '432' = _Diapason);
end;

function TfChants.b440Click( _Event: TJSMouseEvent): Boolean;
begin
     Result:= True;
     Set_Diapason( '440');
end;

function TfChants.b432Click( _Event: TJSMouseEvent): Boolean;
begin
     Result:= True;
     Set_Diapason( '432');
end;

end.
