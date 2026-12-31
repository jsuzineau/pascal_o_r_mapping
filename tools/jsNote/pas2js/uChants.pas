unit uChants;

{$mode objfpc}

interface

uses
    uFrequence,
    JS, Web, Classes, SysUtils;

type
 { TVoix }

 TVoix
 =
  class
  //Gestion du cycle de vie
  public
    constructor Create( _n: String);
  //Attributs
  public
    Note       : String; //nom de note tel que saisi dans la base, exemple: do#3
    Midi       : Integer;
    Libelle    : String; //exemple: Principale, Soprano
    dans_Tutti : Boolean;//False si préfixe m (voix muette dans le Tutti)
  private
    procedure Decode_Pupitres( _Pupitres: String);
  end;

 TVoix_array= array of TVoix;

 { TChant }

 TChant
 =
  class
  //Gestion du cycle de vie
  public
    constructor Create( _o: TJSObject);
  //Attributs
  public
    id   : Integer;
    Titre: String;
    Voix : TVoix_array;
  end;

 { TChants }

 TChants
 =
  class
  //Gestion du cycle de vie
  public
    constructor Create;
    destructor Destroy; override;
  //Chargement
  public
    procedure Charge( _URL: String); async;
  //Liste
  private
    FListe: TList;
    function GetChant( _Index: Integer): TChant;
  public
    function Count: Integer;
    property Chant[ _Index: Integer]: TChant read GetChant; default;
  //Tri
  public
    procedure Trie_par_id;
    procedure Trie_par_Titre;
  end;

function Midi_from_Note_bemol( _Note: String): Integer;

implementation

//uFrequence.Midi_from_Note ne connait que les bémols mib et sib:
//on traite ici tous les bémols comme la note naturelle moins un demi-ton
function Midi_from_Note_bemol( _Note: String): Integer;
var
   i: Integer;
begin
     _Note:= Trim( _Note);
     i:= Length( _Note);
     while (i > 0) and (_Note[i] in ['0'..'9'])
     do
       Dec( i);
     if (i > 1) and ('b' = _Note[i])
     then
         Result:= Midi_from_Note( Copy( _Note, 1, i-1)+Copy( _Note, i+1, Length( _Note)))-1
     else
         Result:= Midi_from_Note( _Note);
end;

{ TVoix }

constructor TVoix.Create( _n: String);
var
   i: Integer;
begin
     inherited Create;
     dans_Tutti:= True;
     Libelle:= '';
     i:= Pos( ':', _n);
     Decode_Pupitres( Copy( _n, 1, i-1));
     Note:= Trim( Copy( _n, i+1, Length( _n)));
     Midi:= Midi_from_Note_bemol( Note);
end;

procedure TVoix.Decode_Pupitres( _Pupitres: String);
var
   i: Integer;
  procedure Ajoute( _Pupitre: String);
  begin
       if '' <> Libelle
       then
           Libelle:= Libelle+', ';
       Libelle:= Libelle+_Pupitre;
  end;
begin
     for i:= 1 to Length( _Pupitres)
     do
       case _Pupitres[i]
       of
         'm': dans_Tutti:= False;
         'p': Ajoute( 'Principale');
         's': Ajoute( 'Soprano'   );
         'a': Ajoute( 'Alto'      );
         't': Ajoute( 'Ténor'     );
         'b': Ajoute( 'Basse'     );
         end;
end;

{ TChant }

constructor TChant.Create( _o: TJSObject);
var
   a: TJSArray;
   i: Integer;
begin
     inherited Create;
     id   := Integer( _o['id'   ]);
     Titre:= String ( _o['titre']);
     a    := TJSArray( _o['voix' ]);
     SetLength( Voix, a.Length);
     for i:= 0 to a.Length-1
     do
       Voix[i]:= TVoix.Create( String( a[i]));
end;

{ TChants }

constructor TChants.Create;
begin
     inherited Create;
     FListe:= TList.Create;
end;

destructor TChants.Destroy;
begin
     FreeAndNil( FListe);
     inherited Destroy;
end;

procedure TChants.Charge( _URL: String); async;
var
   Reponse: TJSResponse;
   a: TJSArray;
   i: Integer;
begin
     Reponse:= await( window.fetch( _URL));
     if not Reponse.ok
     then
         raise Exception.Create( _URL+': '+Reponse.statusText);
     a:= await( TJSArray, Reponse.json);
     FListe.Clear;
     for i:= 0 to a.Length-1
     do
       FListe.Add( TChant.Create( TJSObject( a[i])));
end;

function TChants.GetChant( _Index: Integer): TChant;
begin
     Result:= TChant( FListe[ _Index]);
end;

function TChants.Count: Integer;
begin
     Result:= FListe.Count;
end;

function Compare_id( _a, _b: JSValue): Integer;
begin
     Result:= TChant( _a).id - TChant( _b).id;
end;

function Compare_Titre( _a, _b: JSValue): Integer;
begin
     Result:= TJSString( TChant( _a).Titre).localeCompare( TChant( _b).Titre);
end;

procedure TChants.Trie_par_id;
begin
     FListe.Sort( @Compare_id);
end;

procedure TChants.Trie_par_Titre;
begin
     FListe.Sort( @Compare_Titre);
end;

end.
