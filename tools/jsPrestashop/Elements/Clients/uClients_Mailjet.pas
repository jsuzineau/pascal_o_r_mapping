unit uClients_Mailjet;
{                                                                               |
    Author: Jean SUZINEAU <Jean.Suzineau@wanadoo.fr>                            |
            http://www.mars42.com                                               |
                                                                                |
    Copyright 2026 Jean SUZINEAU - MARS42                                       |
                                                                                |
    This program is free software: you can redistribute it and/or modify        |
    it under the terms of the GNU Lesser General Public License as published by |
    the Free Software Foundation, either version 3 of the License, or           |
    (at your option) any later version.                                         |
                                                                                |
    This program is distributed in the hope that it will be useful,             |
    but WITHOUT ANY WARRANTY; without even the implied warranty of              |
    MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the               |
    GNU Lesser General Public License for more details.                         |
                                                                                |
    You should have received a copy of the GNU Lesser General Public License    |
    along with this program.  If not, see <http://www.gnu.org/licenses/>.       |
                                                                                |
|                                                                               }
{
Préparation de l'audience Mailjet à partir de l'export CSV des clients Prestashop
(séparateur ';', colonnes Titre, Prénom, Nom, Adresse e-mail, Ventes, Inscription, ...).

Classement:
  - cc_Ventes            : Ventes renseigné
  - cc_Titre_sans_ventes : pas de ventes mais civilité (Titre) renseignée
  - cc_Sans_titre        : ni ventes ni civilité, écarté par défaut

Score de suspicion de faux compte (suspect à partir de Score_suspect):
  - ni le prénom ni le nom ne se retrouvent dans l'adresse e-mail        : +1
  - prénom ou nom avec peu de voyelles (lettres tirées au hasard)        : +1 ou +2
  - adresse Gmail avec beaucoup de points (a.bcd.ef.g@gmail.com)         : +2
  - adresse e-mail invalide ou doublon                                   : +5

Fichiers écrits dans le répertoire du CSV source:
  clients_ventes.csv, clients_titre_not_ventes.csv (colonnes d'origine),
  Mailjet.csv (email,Prénom,Nom) et Mailjet_ecartes.csv (trace des lignes écartées).
}

{$mode objfpc}{$H+}

interface

uses
    LazUTF8,
    Classes, SysUtils, csvdocument;

const
     Score_suspect= 2;
     Score_rejet  = 5;

     NomFichier_clients_ventes          = 'clients_ventes.csv';
     NomFichier_clients_titre_not_ventes= 'clients_titre_not_ventes.csv';
     NomFichier_Mailjet                 = 'Mailjet.csv';
     NomFichier_Mailjet_ecartes         = 'Mailjet_ecartes.csv';

type
 TClient_Categorie= ( cc_Ventes, cc_Titre_sans_ventes, cc_Sans_titre);

 { TClient }

 TClient
 =
  class
  //Gestion du cycle de vie
  public
    constructor Create( _Row: Integer);
  //Données
  public
    Row        : Integer;
    Titre      : String;
    Prenom     : String;
    Nom        : String;
    Email      : String;
    Ventes     : String;
    Inscription: String;
  //Classement
  public
    Categorie: TClient_Categorie;
    procedure Classe;
    function Categorie_Libelle: String;
  //Suspicion
  private
    procedure Ajoute_raison( _Points: Integer; _Raison: String);
    procedure Evalue_Email;
    procedure Evalue_Voyelles;
  public
    Score  : Integer;
    Raisons: String;
    procedure Evalue;
    procedure Marque_doublon;
    function Suspect: Boolean;
  //Sélection pour Mailjet
  public
    Retenu: Boolean;
    procedure Initialise_Retenu;
  end;

 TClient_array= array of TClient;

 { TClients }

 TClients
 =
  class
  //Gestion du cycle de vie
  public
    constructor Create;
    destructor Destroy; override;
  //Fichier source
  private
    csv: TCSVDocument;
    FNomFichier: String;
  public
    property NomFichier: String read FNomFichier;
    function Repertoire: String;
  //Colonnes
  private
    iTitre      : Integer;
    iPrenom     : Integer;
    iNom        : Integer;
    iEmail      : Integer;
    iVentes     : Integer;
    iInscription: Integer;
    procedure Trouve_colonnes;
  //Items
  private
    FItems: TClient_array;
    procedure Vide;
    procedure Cree_Items;
    procedure Trie_par_categorie;
    procedure Marque_doublons;
  public
    property Items: TClient_array read FItems;
    function Count: Integer;
    function Count_Categorie( _Categorie: TClient_Categorie): Integer;
    function Count_Retenus: Integer;
    function Count_Suspects: Integer;
  //Chargement
  public
    procedure Charge( _NomFichier: String);
  //Ecriture
  private
    procedure Ecrit_Categorie( _Categorie: TClient_Categorie; _NomFichier: String);
    procedure Ecrit_Mailjet( _NomFichier: String);
    procedure Ecrit_Mailjet_ecartes( _NomFichier: String);
  public
    procedure Ecrit;
  end;

function Normalise( _S: String): String;
function Lettres( _S: String): String;
function Email_valide( _Email: String): Boolean;

implementation

const
     Accents: array[0..15] of String
     =
      ( 'à', 'â', 'ä', 'é', 'è', 'ê', 'ë', 'î', 'ï', 'ô', 'ö', 'ù', 'û', 'ü', 'ç', 'ÿ');
     Sans   : array[0..15] of String
     =
      ( 'a', 'a', 'a', 'e', 'e', 'e', 'e', 'i', 'i', 'o', 'o', 'u', 'u', 'u', 'c', 'y');

     Libelles_Categorie: array[TClient_Categorie] of String
     =
      ( 'Ventes', 'Titre sans ventes', 'Sans titre');

//minuscules sans accents
function Normalise( _S: String): String;
var
   I: Integer;
begin
     Result:= UTF8LowerCase( Trim( _S));
     for I:= Low( Accents) to High( Accents)
     do
       Result:= StringReplace( Result, Accents[I], Sans[I], [rfReplaceAll]);
     Result:= StringReplace( Result, 'œ', 'oe', [rfReplaceAll]);
     Result:= StringReplace( Result, 'æ', 'ae', [rfReplaceAll]);
end;

//uniquement les lettres a..z de la chaine normalisée
function Lettres( _S: String): String;
var
   S: String;
   C: Char;
begin
     Result:= '';
     S:= Normalise( _S);
     for C in S
     do
       if C in ['a'..'z']
       then
           Result:= Result + C;
end;

function Email_valide( _Email: String): Boolean;
var
   iArobase: Integer;
   Domaine: String;
begin
     iArobase:= Pos( '@', _Email);
     Result:= (Pos( ' ', _Email) = 0) and (iArobase > 1);
     if Result
     then
         begin
         Domaine:= Copy( _Email, iArobase+1, MaxInt);
         Result:=     (Pos( '@', Domaine) = 0)
                  and (Pos( '.', Domaine) > 1)
                  and (Domaine[Length( Domaine)] <> '.');
         end;
end;

//proportion de voyelles parmi les lettres, -1 si trop court pour juger
function Taux_voyelles( _S: String): Double;
var
   L: String;
   C: Char;
   nVoyelles: Integer;
begin
     L:= Lettres( _S);
     if Length( L) < 4
     then
         Result:= -1
     else
         begin
         nVoyelles:= 0;
         for C in L
         do
           if C in ['a','e','i','o','u','y']
           then
               Inc( nVoyelles);
         Result:= nVoyelles / Length( L);
         end;
end;

//le début (4 lettres) du prénom ou du nom se retrouve dans la partie locale de l'email
function Nom_dans_Email( _Nom, _Local: String): Boolean;
var
   L: String;
begin
     L:= Lettres( _Nom);
     Result:= Length( L) >= 3;
     if Result
     then
         Result:= Pos( Copy( L, 1, 4), _Local) > 0;
end;

{ TClient }

constructor TClient.Create( _Row: Integer);
begin
     Row    := _Row;
     Score  := 0;
     Raisons:= '';
     Retenu := False;
end;

procedure TClient.Classe;
begin
     if Trim( Ventes) <> ''
     then
         Categorie:= cc_Ventes
     else
         if Trim( Titre) <> ''
         then
             Categorie:= cc_Titre_sans_ventes
         else
             Categorie:= cc_Sans_titre;
end;

function TClient.Categorie_Libelle: String;
begin
     Result:= Libelles_Categorie[Categorie];
end;

procedure TClient.Ajoute_raison( _Points: Integer; _Raison: String);
begin
     Score:= Score + _Points;
     if Raisons <> ''
     then
         Raisons:= Raisons + ', ';
     Raisons:= Raisons + _Raison;
end;

procedure TClient.Evalue_Email;
var
   iArobase: Integer;
   Local, Domaine: String;
begin
     if not Email_valide( Email)
     then
         Ajoute_raison( Score_rejet, 'email invalide')
     else
         begin
         iArobase:= Pos( '@', Email);
         Local  := LowerCase( Copy( Email, 1, iArobase-1));
         Domaine:= LowerCase( Copy( Email, iArobase+1, MaxInt));

         if not (   Nom_dans_Email( Prenom, Lettres( Local))
                 or Nom_dans_Email( Nom   , Lettres( Local)))
         then
             Ajoute_raison( 1, 'nom absent de l''email');

         if     ((Domaine = 'gmail.com') or (Domaine = 'googlemail.com'))
            and (Length( Local) - Length( StringReplace( Local, '.', '', [rfReplaceAll])) >= 3)
         then
             Ajoute_raison( 2, 'points Gmail');
         end;
end;

procedure TClient.Evalue_Voyelles;
var
   tPrenom, tNom, tMin: Double;
begin
     tPrenom:= Taux_voyelles( Prenom);
     tNom   := Taux_voyelles( Nom   );
     tMin:= tPrenom;
     if (tMin < 0) or ((tNom >= 0) and (tNom < tMin))
     then
         tMin:= tNom;

     if tMin < 0
     then
         //trop court pour juger
     else
         if tMin < 0.2
         then
             Ajoute_raison( 2, 'nom sans voyelles')
         else
             if tMin < 0.3
             then
                 Ajoute_raison( 1, 'peu de voyelles');
end;

procedure TClient.Evalue;
begin
     Score  := 0;
     Raisons:= '';
     Evalue_Email;
     Evalue_Voyelles;
end;

procedure TClient.Marque_doublon;
begin
     Ajoute_raison( Score_rejet, 'doublon');
     Retenu:= False;
end;

function TClient.Suspect: Boolean;
begin
     Result:= Score >= Score_suspect;
end;

procedure TClient.Initialise_Retenu;
begin
     case Categorie
     of
       cc_Ventes:
         Retenu:= Score < Score_rejet;
       cc_Titre_sans_ventes:
         Retenu:= not Suspect;
       else
         Retenu:= False;
       end;
end;

{ TClients }

constructor TClients.Create;
begin
     csv:= TCSVDocument.Create;
     csv.Delimiter:= ';';
     FNomFichier:= '';
     SetLength( FItems, 0);
end;

destructor TClients.Destroy;
begin
     Vide;
     FreeAndNil( csv);
     inherited Destroy;
end;

function TClients.Repertoire: String;
begin
     Result:= IncludeTrailingPathDelimiter( ExtractFilePath( FNomFichier));
end;

procedure TClients.Trouve_colonnes;
var
   Col: Integer;
   Entetes: TStringList;
  function Colonne( _Nom: String; _Obligatoire: Boolean): Integer;
  begin
       Result:= Entetes.IndexOf( _Nom);
       if (Result < 0) and _Obligatoire
       then
           raise Exception.Create(  'Colonne "'+_Nom+'" introuvable dans '+FNomFichier+#13#10
                                   +'(en-têtes attendus: Titre, Prénom, Nom, Adresse e-mail, Ventes)');
  end;
begin
     Entetes:= TStringList.Create;
     try
        for Col:= 0 to csv.ColCount[0]-1
        do
          Entetes.Add( Lettres( csv.Cells[Col, 0]));
        iTitre      := Colonne( 'titre'       , True );
        iPrenom     := Colonne( 'prenom'      , True );
        iNom        := Colonne( 'nom'         , True );
        iEmail      := Colonne( 'adresseemail', True );
        iVentes     := Colonne( 'ventes'      , True );
        iInscription:= Colonne( 'inscription' , False);
     finally
            FreeAndNil( Entetes);
            end;
end;

procedure TClients.Vide;
var
   I: Integer;
begin
     for I:= Low( FItems) to High( FItems)
     do
       FreeAndNil( FItems[I]);
     SetLength( FItems, 0);
end;

procedure TClients.Cree_Items;
var
   Row: Integer;
   c: TClient;
begin
     for Row:= 1 to csv.RowCount-1
     do
       if Trim( csv.Cells[iEmail, Row]) <> ''
       then
           begin
           c:= TClient.Create( Row);
           c.Titre  := csv.Cells[iTitre  , Row];
           c.Prenom := csv.Cells[iPrenom , Row];
           c.Nom    := csv.Cells[iNom    , Row];
           c.Email  := Trim( csv.Cells[iEmail, Row]);
           c.Ventes := csv.Cells[iVentes , Row];
           if iInscription >= 0
           then
               c.Inscription:= csv.Cells[iInscription, Row];
           c.Classe;
           c.Evalue;
           c.Initialise_Retenu;
           SetLength( FItems, Length( FItems)+1);
           FItems[High( FItems)]:= c;
           end;
end;

//tri stable par catégorie (Ventes, puis Titre sans ventes, puis Sans titre)
procedure TClients.Trie_par_categorie;
var
   Trie: TClient_array;
   Categorie: TClient_Categorie;
   I, N: Integer;
begin
     SetLength( Trie, Length( FItems));
     N:= 0;
     for Categorie:= Low( TClient_Categorie) to High( TClient_Categorie)
     do
       for I:= Low( FItems) to High( FItems)
       do
         if FItems[I].Categorie = Categorie
         then
             begin
             Trie[N]:= FItems[I];
             Inc( N);
             end;
     FItems:= Trie;
end;

//on garde la première occurrence de chaque email (donc de préférence celle avec ventes)
procedure TClients.Marque_doublons;
var
   Vus: TStringList;
   I: Integer;
   Cle: String;
begin
     Vus:= TStringList.Create;
     try
        Vus.Sorted:= True;
        for I:= Low( FItems) to High( FItems)
        do
          begin
          Cle:= LowerCase( FItems[I].Email);
          if Vus.IndexOf( Cle) >= 0
          then
              FItems[I].Marque_doublon
          else
              Vus.Add( Cle);
          end;
     finally
            FreeAndNil( Vus);
            end;
end;

function TClients.Count: Integer;
begin
     Result:= Length( FItems);
end;

function TClients.Count_Categorie( _Categorie: TClient_Categorie): Integer;
var
   c: TClient;
begin
     Result:= 0;
     for c in FItems
     do
       if c.Categorie = _Categorie
       then
           Inc( Result);
end;

function TClients.Count_Retenus: Integer;
var
   c: TClient;
begin
     Result:= 0;
     for c in FItems
     do
       if c.Retenu
       then
           Inc( Result);
end;

function TClients.Count_Suspects: Integer;
var
   c: TClient;
begin
     Result:= 0;
     for c in FItems
     do
       if c.Suspect
       then
           Inc( Result);
end;

procedure TClients.Charge( _NomFichier: String);
var
   Entete: String;
begin
     Vide;
     FNomFichier:= _NomFichier;
     csv.LoadFromFile( _NomFichier);
     if csv.RowCount < 1
     then
         raise Exception.Create( 'Fichier vide: '+_NomFichier);

     //suppression d'un éventuel BOM UTF-8
     Entete:= csv.Cells[0, 0];
     if Copy( Entete, 1, 3) = #$EF#$BB#$BF
     then
         csv.Cells[0, 0]:= Copy( Entete, 4, MaxInt);

     Trouve_colonnes;
     Cree_Items;
     Trie_par_categorie;
     Marque_doublons;
end;

procedure TClients.Ecrit_Categorie( _Categorie: TClient_Categorie; _NomFichier: String);
var
   d: TCSVDocument;
   c: TClient;
   Col, Row: Integer;
begin
     d:= TCSVDocument.Create;
     try
        d.Delimiter:= ';';
        for Col:= 0 to csv.ColCount[0]-1
        do
          d.Cells[Col, 0]:= csv.Cells[Col, 0];
        Row:= 0;
        for c in FItems
        do
          if c.Categorie = _Categorie
          then
              begin
              Inc( Row);
              for Col:= 0 to csv.ColCount[c.Row]-1
              do
                d.Cells[Col, Row]:= csv.Cells[Col, c.Row];
              end;
        d.SaveToFile( _NomFichier);
     finally
            FreeAndNil( d);
            end;
end;

procedure TClients.Ecrit_Mailjet( _NomFichier: String);
var
   d: TCSVDocument;
   c: TClient;
   Row: Integer;
begin
     d:= TCSVDocument.Create;
     try
        d.Delimiter:= ',';
        d.Cells[0, 0]:= 'email';
        d.Cells[1, 0]:= 'Prénom';
        d.Cells[2, 0]:= 'Nom';
        Row:= 0;
        for c in FItems
        do
          if c.Retenu
          then
              begin
              Inc( Row);
              d.Cells[0, Row]:= c.Email;
              d.Cells[1, Row]:= Trim( c.Prenom);
              d.Cells[2, Row]:= Trim( c.Nom);
              end;
        d.SaveToFile( _NomFichier);
     finally
            FreeAndNil( d);
            end;
end;

procedure TClients.Ecrit_Mailjet_ecartes( _NomFichier: String);
var
   d: TCSVDocument;
   c: TClient;
   Row: Integer;
begin
     d:= TCSVDocument.Create;
     try
        d.Delimiter:= ';';
        d.Cells[0, 0]:= 'email';
        d.Cells[1, 0]:= 'Prénom';
        d.Cells[2, 0]:= 'Nom';
        d.Cells[3, 0]:= 'Catégorie';
        d.Cells[4, 0]:= 'Score';
        d.Cells[5, 0]:= 'Raisons';
        Row:= 0;
        for c in FItems
        do
          if not c.Retenu
          then
              begin
              Inc( Row);
              d.Cells[0, Row]:= c.Email;
              d.Cells[1, Row]:= Trim( c.Prenom);
              d.Cells[2, Row]:= Trim( c.Nom);
              d.Cells[3, Row]:= c.Categorie_Libelle;
              d.Cells[4, Row]:= IntToStr( c.Score);
              d.Cells[5, Row]:= c.Raisons;
              end;
        d.SaveToFile( _NomFichier);
     finally
            FreeAndNil( d);
            end;
end;

procedure TClients.Ecrit;
begin
     Ecrit_Categorie( cc_Ventes           , Repertoire+NomFichier_clients_ventes          );
     Ecrit_Categorie( cc_Titre_sans_ventes, Repertoire+NomFichier_clients_titre_not_ventes);
     Ecrit_Mailjet        ( Repertoire+NomFichier_Mailjet        );
     Ecrit_Mailjet_ecartes( Repertoire+NomFichier_Mailjet_ecartes);
end;

end.
