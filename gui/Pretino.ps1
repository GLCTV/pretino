# Programul Pretino (WPF). Versiunea proprie a programului e in ..\versiune-program.txt.
# Fisierul trebuie sa ramana DOAR ASCII (PowerShell 5.1 il citeste ANSI): diacriticele se scriu ca entitati XML (&#x103; etc.).
# Pornire fara fereastra CMD: Pretino.bat -> gui\Porneste-ascuns.vbs -> acest script (PowerShell ascuns).
Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
$Root = Split-Path -Parent $PSScriptRoot
$AppVersion = (Get-Content (Join-Path $Root 'versiune-program.txt') -ErrorAction SilentlyContinue | Select-Object -First 1)
if (-not $AppVersion) { $AppVersion = '?' }
$env:Path = "$env:USERPROFILE\.bun\bin;$env:ProgramFiles\Git\cmd;$env:Path"
$LogDir = Join-Path $Root 'logs'
$LocalDir = Join-Path $Root '.pretino-local'
New-Item -ItemType Directory -Force -Path $LogDir | Out-Null
$script:Proc = $null          # procesul pasului curent (sarcinile din program)
$script:ProcC = $null         # procesul campaniilor PC Garage
$script:ProcPull = $null      # git pull pornit in fundal la deschiderea programului
$script:PullStart = $null
$script:Preview = $null
$script:LogFile = $null
$script:Oprit = $false
$script:InSarcina = $false    # o sarcina (unul sau mai multi pasi) ruleaza
$script:Pasi = @()
$script:IdxPas = -1
$script:LaFinal = $null
$script:NumeSarcina = ''
$script:Avertismente = 0
$script:InTick = $false
$script:JurnalLung = -1
$script:JurnalFiltru = $false
$script:NrPeMagazin = @{}
$script:BackupDir = $null

# Programul ruleaza fara consola: orice eroare grava se scrie in logs\eroare-program.txt si apare intr-un mesaj
trap {
  try { ("{0}  {1}`n{2}`n" -f (Get-Date), $_, $_.ScriptStackTrace) | Out-File (Join-Path $LogDir 'eroare-program.txt') -Append -Encoding UTF8 } catch {}
  [void][System.Windows.MessageBox]::Show("Programul Pretino s-a oprit cu o eroare:`n`n$_`n`nDetalii in logs\eroare-program.txt - trimite captura acestui mesaj lui Claude.", 'Pretino - eroare', 'OK', 'Error')
  exit 1
}

[xml]$xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Pretino v$AppVersion" Width="1200" Height="860" MinWidth="1000" MinHeight="660" WindowStartupLocation="CenterScreen"
        WindowStyle="None" ResizeMode="CanResize" Background="#0a1110" Foreground="#e6eeec" FontFamily="Segoe UI" FontSize="13"
        TextOptions.TextFormattingMode="Display" UseLayoutRounding="True">
  <WindowChrome.WindowChrome>
    <WindowChrome CaptionHeight="52" ResizeBorderThickness="6" GlassFrameThickness="0" CornerRadius="0" UseAeroCaptionButtons="False"/>
  </WindowChrome.WindowChrome>
  <Window.Resources>
    <!-- Logo Pretino: P teal + sageata in jos portocalie -->
    <DrawingImage x:Key="LogoImg"><DrawingImage.Drawing><DrawingGroup>
      <GeometryDrawing Brush="#00000000" Geometry="M0,0 H64 V64 H0 Z"/>
      <GeometryDrawing Geometry="F0 M20,4 H38 A15,15 0 0 1 38,34 H32 V44 H20 Z M31.5,19 A5.5,5.5 0 1 0 42.5,19 A5.5,5.5 0 1 0 31.5,19 Z">
        <GeometryDrawing.Brush><LinearGradientBrush StartPoint="0,0" EndPoint="1,1"><GradientStop Color="#5eead4" Offset="0"/><GradientStop Color="#14b8a6" Offset="1"/></LinearGradientBrush></GeometryDrawing.Brush>
      </GeometryDrawing>
      <GeometryDrawing Geometry="M11,38 H41 L26,60 Z">
        <GeometryDrawing.Brush><LinearGradientBrush StartPoint="0,0" EndPoint="0,1"><GradientStop Color="#fbbf24" Offset="0"/><GradientStop Color="#f97316" Offset="1"/></LinearGradientBrush></GeometryDrawing.Brush>
      </GeometryDrawing>
    </DrawingGroup></DrawingImage.Drawing></DrawingImage>
    <!-- Iconita aplicatiei (bara de activitati + scurtatura): patrat teal rotunjit -->
    <DrawingImage x:Key="IconImg"><DrawingImage.Drawing><DrawingGroup>
      <GeometryDrawing Brush="#0f766e"><GeometryDrawing.Geometry><RectangleGeometry Rect="0,0,64,64" RadiusX="15" RadiusY="15"/></GeometryDrawing.Geometry></GeometryDrawing>
      <DrawingGroup><DrawingGroup.Transform><TransformGroup><ScaleTransform ScaleX="0.78" ScaleY="0.78"/><TranslateTransform X="6" Y="6"/></TransformGroup></DrawingGroup.Transform>
        <GeometryDrawing Brush="White" Geometry="F0 M20,4 H38 A15,15 0 0 1 38,34 H32 V44 H20 Z M31.5,19 A5.5,5.5 0 1 0 42.5,19 A5.5,5.5 0 1 0 31.5,19 Z"/>
        <GeometryDrawing Brush="#fbbf24" Geometry="M11,38 H41 L26,60 Z"/>
      </DrawingGroup>
    </DrawingGroup></DrawingImage.Drawing></DrawingImage>

    <Style x:Key="Card" TargetType="Border">
      <Setter Property="Background" Value="#101b1a"/><Setter Property="BorderBrush" Value="#1c2d2a"/><Setter Property="BorderThickness" Value="1"/>
      <Setter Property="CornerRadius" Value="14"/><Setter Property="Padding" Value="20,18"/><Setter Property="Margin" Value="0,0,0,16"/>
    </Style>
    <Style x:Key="H1" TargetType="TextBlock"><Setter Property="FontSize" Value="16"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="Foreground" Value="#f3f8f7"/><Setter Property="Margin" Value="0,0,0,4"/></Style>
    <Style x:Key="Sectiune" TargetType="TextBlock"><Setter Property="FontSize" Value="11"/><Setter Property="FontWeight" Value="Bold"/><Setter Property="Foreground" Value="#5f7a75"/><Setter Property="Margin" Value="2,4,0,10"/></Style>
    <Style x:Key="Muted" TargetType="TextBlock"><Setter Property="Foreground" Value="#8ba29e"/><Setter Property="TextWrapping" Value="Wrap"/><Setter Property="LineHeight" Value="19"/></Style>
    <Style x:Key="Icon" TargetType="TextBlock"><Setter Property="FontFamily" Value="Segoe MDL2 Assets"/><Setter Property="VerticalAlignment" Value="Center"/></Style>

    <Style TargetType="TextBox">
      <Setter Property="Background" Value="#0b1413"/><Setter Property="Foreground" Value="#e6eeec"/><Setter Property="BorderBrush" Value="#243633"/>
      <Setter Property="CaretBrush" Value="#5eead4"/><Setter Property="Padding" Value="10,7"/><Setter Property="SelectionBrush" Value="#14b8a6"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="TextBox">
        <Border Name="Bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="9">
          <ScrollViewer x:Name="PART_ContentHost" Margin="{TemplateBinding Padding}" VerticalAlignment="Stretch"/>
        </Border>
        <ControlTemplate.Triggers><Trigger Property="IsKeyboardFocused" Value="True"><Setter TargetName="Bd" Property="BorderBrush" Value="#14b8a6"/></Trigger></ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style TargetType="ListBox"><Setter Property="Background" Value="#0b1413"/><Setter Property="Foreground" Value="#dbe6e4"/><Setter Property="BorderThickness" Value="0"/><Setter Property="Padding" Value="4"/></Style>
    <Style TargetType="CheckBox"><Setter Property="Foreground" Value="#dbe6e4"/><Setter Property="Cursor" Value="Hand"/></Style>

    <Style x:Key="Btn" TargetType="Button">
      <Setter Property="Foreground" Value="White"/><Setter Property="FontWeight" Value="SemiBold"/><Setter Property="FontSize" Value="13"/>
      <Setter Property="Padding" Value="16,10"/><Setter Property="Margin" Value="0,0,8,8"/><Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Background" Value="#22312f"/><Setter Property="BorderBrush" Value="Transparent"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Grid>
          <Border Name="Bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" CornerRadius="10"/>
          <Border Name="Hv" Background="White" Opacity="0" CornerRadius="10"/>
          <ContentPresenter Margin="{TemplateBinding Padding}" HorizontalAlignment="Center" VerticalAlignment="Center"/>
        </Grid>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Hv" Property="Opacity" Value="0.09"/></Trigger>
          <Trigger Property="IsPressed" Value="True"><Setter TargetName="Hv" Property="Opacity" Value="0.18"/></Trigger>
          <Trigger Property="IsEnabled" Value="False"><Setter Property="Opacity" Value="0.38"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="BtnVerde" TargetType="Button" BasedOn="{StaticResource Btn}">
      <Setter Property="Background"><Setter.Value><LinearGradientBrush StartPoint="0,0" EndPoint="1,1"><GradientStop Color="#14b8a6" Offset="0"/><GradientStop Color="#0d7a70" Offset="1"/></LinearGradientBrush></Setter.Value></Setter>
    </Style>
    <Style x:Key="BtnAlbastru" TargetType="Button" BasedOn="{StaticResource Btn}">
      <Setter Property="Background"><Setter.Value><LinearGradientBrush StartPoint="0,0" EndPoint="1,1"><GradientStop Color="#3b82f6" Offset="0"/><GradientStop Color="#2453c9" Offset="1"/></LinearGradientBrush></Setter.Value></Setter>
    </Style>
    <Style x:Key="BtnPortocaliu" TargetType="Button" BasedOn="{StaticResource Btn}">
      <Setter Property="Background"><Setter.Value><LinearGradientBrush StartPoint="0,0" EndPoint="1,1"><GradientStop Color="#fb923c" Offset="0"/><GradientStop Color="#df5a0c" Offset="1"/></LinearGradientBrush></Setter.Value></Setter>
    </Style>
    <Style x:Key="BtnRosu" TargetType="Button" BasedOn="{StaticResource Btn}">
      <Setter Property="Background"><Setter.Value><LinearGradientBrush StartPoint="0,0" EndPoint="1,1"><GradientStop Color="#fb7185" Offset="0"/><GradientStop Color="#d61f3c" Offset="1"/></LinearGradientBrush></Setter.Value></Setter>
    </Style>
    <Style x:Key="BtnGri" TargetType="Button" BasedOn="{StaticResource Btn}">
      <Setter Property="Background" Value="#16231f"/><Setter Property="BorderBrush" Value="#29403b"/><Setter Property="Foreground" Value="#d4e2df"/>
    </Style>
    <Style x:Key="BtnFereastra" TargetType="Button">
      <Setter Property="Width" Value="48"/><Setter Property="Height" Value="40"/><Setter Property="Foreground" Value="#9fb3af"/><Setter Property="Background" Value="Transparent"/>
      <Setter Property="FontFamily" Value="Segoe MDL2 Assets"/><Setter Property="FontSize" Value="10"/><Setter Property="WindowChrome.IsHitTestVisibleInChrome" Value="True"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border Name="Bd" Background="{TemplateBinding Background}" CornerRadius="8"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Bd" Property="Background" Value="#1c2c29"/><Setter Property="Foreground" Value="White"/></Trigger></ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="BtnInchide" TargetType="Button" BasedOn="{StaticResource BtnFereastra}">
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <Border Name="Bd" Background="{TemplateBinding Background}" CornerRadius="8"><ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/></Border>
        <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Bd" Property="Background" Value="#e11d48"/><Setter Property="Foreground" Value="White"/></Trigger></ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Nav" TargetType="RadioButton">
      <Setter Property="Foreground" Value="#93a8a4"/><Setter Property="Cursor" Value="Hand"/><Setter Property="Margin" Value="0,0,0,4"/><Setter Property="GroupName" Value="nav"/><Setter Property="FontSize" Value="14"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="RadioButton">
        <Border Name="Bd" Background="Transparent" BorderBrush="Transparent" BorderThickness="3,0,0,0" CornerRadius="10" Padding="12,11"><ContentPresenter/></Border>
        <ControlTemplate.Triggers>
          <Trigger Property="IsMouseOver" Value="True"><Setter TargetName="Bd" Property="Background" Value="#13211f"/></Trigger>
          <Trigger Property="IsChecked" Value="True"><Setter TargetName="Bd" Property="Background" Value="#12302b"/><Setter TargetName="Bd" Property="BorderBrush" Value="#2dd4bf"/><Setter Property="Foreground" Value="White"/></Trigger>
        </ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Badge" TargetType="Border"><Setter Property="Width" Value="38"/><Setter Property="Height" Value="38"/><Setter Property="CornerRadius" Value="11"/><Setter Property="Margin" Value="0,0,14,0"/><Setter Property="VerticalAlignment" Value="Top"/></Style>
    <Style x:Key="Bara" TargetType="ProgressBar">
      <Setter Property="Height" Value="8"/><Setter Property="Foreground" Value="#2dd4bf"/><Setter Property="Background" Value="#16231f"/><Setter Property="BorderThickness" Value="0"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="ProgressBar">
        <Border CornerRadius="4" Background="{TemplateBinding Background}" ClipToBounds="True">
          <Grid>
            <Border Name="PART_Track"/>
            <Border Name="PART_Indicator" HorizontalAlignment="Left" CornerRadius="4" Background="{TemplateBinding Foreground}"/>
          </Grid>
        </Border>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Link" TargetType="Button">
      <Setter Property="Foreground" Value="#5eead4"/><Setter Property="Background" Value="Transparent"/><Setter Property="Cursor" Value="Hand"/><Setter Property="FontSize" Value="12"/><Setter Property="Margin" Value="0,0,14,0"/>
      <Setter Property="Template"><Setter.Value><ControlTemplate TargetType="Button">
        <TextBlock Name="T" Text="{Binding Content, RelativeSource={RelativeSource TemplatedParent}}" Foreground="{TemplateBinding Foreground}"/>
        <ControlTemplate.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter TargetName="T" Property="TextDecorations" Value="Underline"/></Trigger></ControlTemplate.Triggers>
      </ControlTemplate></Setter.Value></Setter>
    </Style>
    <Style x:Key="Tile" TargetType="Border">
      <Setter Property="Background" Value="#0b1413"/><Setter Property="BorderBrush" Value="#1c2d2a"/><Setter Property="BorderThickness" Value="1"/><Setter Property="CornerRadius" Value="11"/><Setter Property="Padding" Value="14,10"/>
    </Style>
    <Style x:Key="TileNr" TargetType="TextBlock"><Setter Property="FontSize" Value="22"/><Setter Property="FontWeight" Value="Bold"/><Setter Property="Foreground" Value="#f3f8f7"/></Style>
  </Window.Resources>

  <Border Name="Radacina" BorderBrush="#1c2d2a" BorderThickness="1">
    <Grid>
      <Grid.ColumnDefinitions><ColumnDefinition Width="240"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>

      <!-- ===== Bara laterala ===== -->
      <Border Background="#0d1716" BorderBrush="#182725" BorderThickness="0,0,1,0">
        <DockPanel Margin="16,14,16,16">
          <StackPanel DockPanel.Dock="Top" Orientation="Horizontal" Margin="4,0,0,28">
            <Image Source="{StaticResource LogoImg}" Width="40" Height="40"/>
            <StackPanel Margin="8,0,0,0" VerticalAlignment="Center">
              <TextBlock FontSize="21" FontWeight="Bold"><Run Text="Pretino" Foreground="#f3f8f7"/><Run Text=".ro" Foreground="#2dd4bf"/></TextBlock>
              <TextBlock Text="Panou de administrare" Foreground="#5f7a75" FontSize="11"/>
            </StackPanel>
          </StackPanel>

          <StackPanel DockPanel.Dock="Bottom">
            <Border Background="#101d1b" BorderBrush="#1c2d2a" BorderThickness="1" CornerRadius="12" Padding="14,12" Margin="0,0,0,10">
              <StackPanel>
                <DockPanel Margin="0,0,0,8">
                  <Border DockPanel.Dock="Right" Background="#12302b" CornerRadius="6" Padding="8,2"><TextBlock Name="VersiuneTxt" Text="v$AppVersion" Foreground="#5eead4" FontWeight="SemiBold" FontSize="12"/></Border>
                  <TextBlock Text="Programul" Foreground="#8ba29e" VerticalAlignment="Center"/>
                </DockPanel>
                <Button Name="BProgram" Style="{StaticResource BtnVerde}" Margin="0" HorizontalAlignment="Stretch" ToolTip="Aduce ultima versiune a programului de pe GitHub">
                  <StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Icon}" Text="&#xE895;" Margin="0,0,8,0"/><TextBlock Text="Actualizeaz&#x103; programul"/></StackPanel>
                </Button>
              </StackPanel>
            </Border>
            <Button Name="BSite" Style="{StaticResource BtnGri}" Margin="0,0,0,6" HorizontalAlignment="Stretch" ToolTip="Deschide pretino.ro">
              <StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Icon}" Text="&#xE774;" Margin="0,0,8,0"/><TextBlock Text="Deschide pretino.ro"/></StackPanel>
            </Button>
            <Button Name="BScurtatura" Style="{StaticResource BtnGri}" Margin="0" HorizontalAlignment="Stretch" ToolTip="Pune pe Desktop o scurt&#x103;tur&#x103; Pretino care porne&#x219;te programul direct, f&#x103;r&#x103; nicio fereastr&#x103; neagr&#x103;">
              <StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Icon}" Text="&#xE71B;" Margin="0,0,8,0"/><TextBlock Text="Scurt&#x103;tur&#x103; pe Desktop"/></StackPanel>
            </Button>
          </StackPanel>

          <StackPanel>
            <TextBlock Text="MENIU" Style="{StaticResource Sectiune}" Margin="6,0,0,8"/>
            <RadioButton Name="NavAcasa" Style="{StaticResource Nav}" IsChecked="True" Tag="Acas&#x103;|Fluxul zilnic: actualizezi ofertele, verifici local, publici pe site.">
              <StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Icon}" Text="&#xE80F;" FontSize="16" Width="30"/><TextBlock Text="Acas&#x103;"/></StackPanel>
            </RadioButton>
            <RadioButton Name="NavMagazine" Style="{StaticResource Nav}" Tag="Magazine|Actualizeaz&#x103; un singur magazin, vezi cum a mers ultima citire sau opre&#x219;te-l temporar de pe site.">
              <StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Icon}" Text="&#xE719;" FontSize="16" Width="30"/><TextBlock Text="Magazine"/></StackPanel>
            </RadioButton>
            <RadioButton Name="NavCampanii" Style="{StaticResource Nav}" Tag="Campanii PC Garage|Cite&#x219;te ofertele cu discount de la PC Garage. Nu public&#x103; nimic pe site.">
              <StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Icon}" Text="&#xE789;" FontSize="16" Width="30"/><TextBlock Text="Campanii PC Garage"/></StackPanel>
            </RadioButton>
            <RadioButton Name="NavSeo" Style="{StaticResource Nav}" Tag="SEO: Google &#x219;i Bing|Verific&#x103;ri &#x219;i trimitere c&#x103;tre motoarele de c&#x103;utare. Folose&#x219;te-le dup&#x103; PUBLIC&#x102; LIVE.">
              <StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Icon}" Text="&#xE721;" FontSize="16" Width="30"/><TextBlock Text="SEO: Google &#x219;i Bing"/></StackPanel>
            </RadioButton>
          </StackPanel>
        </DockPanel>
      </Border>

      <!-- ===== Zona principala ===== -->
      <Grid Grid.Column="1">
        <Grid.RowDefinitions><RowDefinition Height="76"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>

        <DockPanel Margin="28,12,10,0">
          <StackPanel DockPanel.Dock="Right" Orientation="Horizontal" VerticalAlignment="Top">
            <Button Name="BMin" Style="{StaticResource BtnFereastra}" Content="&#xE921;" ToolTip="Minimizeaz&#x103;"/>
            <Button Name="BMax" Style="{StaticResource BtnFereastra}" Content="&#xE922;" ToolTip="M&#x103;re&#x219;te"/>
            <Button Name="BClose" Style="{StaticResource BtnInchide}" Content="&#xE8BB;" ToolTip="&#xCE;nchide"/>
          </StackPanel>
          <StackPanel VerticalAlignment="Center" Margin="0,0,0,4">
            <TextBlock Name="TitluPagina" Text="Acas&#x103;" FontSize="24" FontWeight="Bold" Foreground="#f3f8f7"/>
            <TextBlock Name="SubtitluPagina" Text="Fluxul zilnic: actualizezi ofertele, verifici local, publici pe site." Foreground="#7d948f" Margin="0,2,0,0"/>
          </StackPanel>
        </DockPanel>
        <ProgressBar Name="Progres" Grid.Row="0" VerticalAlignment="Bottom" Height="2" IsIndeterminate="True" Visibility="Hidden" Foreground="#2dd4bf" Background="Transparent" BorderThickness="0"/>

        <!-- Starea curenta (comuna tuturor paginilor) + pasii sarcinii in curs -->
        <Grid Grid.Row="1">
          <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
          <Border Name="StareBox" Margin="28,14,28,6" Background="#101b1a" BorderBrush="#16a34a" BorderThickness="1" CornerRadius="12" Padding="16,12">
            <StackPanel>
              <DockPanel>
                <Button Name="BOpreste" DockPanel.Dock="Right" Style="{StaticResource BtnPortocaliu}" Margin="12,0,0,0" Padding="14,6" Visibility="Collapsed" ToolTip="Opre&#x219;te ce ruleaz&#x103; acum">
                  <StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Icon}" Text="&#xE71A;" Margin="0,0,6,0"/><TextBlock Text="Opre&#x219;te"/></StackPanel>
                </Button>
                <Ellipse Name="StareDot" Width="10" Height="10" Fill="#16a34a" VerticalAlignment="Center" Margin="0,0,12,0"/>
                <TextBlock Name="Stare" FontSize="14" FontWeight="SemiBold" TextWrapping="Wrap" Text="Gata de lucru." VerticalAlignment="Center"/>
              </DockPanel>
              <WrapPanel Name="PasiPanel" Margin="22,10,0,0" Visibility="Collapsed"/>
            </StackPanel>
          </Border>

          <!-- Pagina ACASA -->
          <ScrollViewer Name="PgAcasa" Grid.Row="1" VerticalScrollBarVisibility="Auto" Padding="28,10,28,0">
            <StackPanel>
              <UniformGrid Columns="3" Margin="0,0,0,6">
                <Border Style="{StaticResource Card}" Margin="0,0,8,14">
                  <DockPanel>
                    <Border Style="{StaticResource Badge}" Background="#12302b"><TextBlock Style="{StaticResource Icon}" Text="&#xE8EC;" FontSize="17" Foreground="#5eead4" HorizontalAlignment="Center"/></Border>
                    <StackPanel><TextBlock Name="StatOferte" Text="-" FontSize="26" FontWeight="Bold" Foreground="#f3f8f7"/><TextBlock Text="oferte &#xEE;n catalog" Style="{StaticResource Muted}"/></StackPanel>
                  </DockPanel>
                </Border>
                <Border Style="{StaticResource Card}" Margin="8,0,8,14">
                  <DockPanel>
                    <Border Style="{StaticResource Badge}" Background="#2b2310"><TextBlock Style="{StaticResource Icon}" Text="&#xE719;" FontSize="17" Foreground="#fbbf24" HorizontalAlignment="Center"/></Border>
                    <StackPanel><TextBlock Name="StatMagazine" Text="-" FontSize="26" FontWeight="Bold" Foreground="#f3f8f7"/><TextBlock Text="magazine active" Style="{StaticResource Muted}"/></StackPanel>
                  </DockPanel>
                </Border>
                <Border Style="{StaticResource Card}" Margin="8,0,0,14">
                  <DockPanel>
                    <Border Style="{StaticResource Badge}" Background="#1a2140"><TextBlock Style="{StaticResource Icon}" Text="&#xE787;" FontSize="17" Foreground="#93b4ff" HorizontalAlignment="Center"/></Border>
                    <StackPanel><TextBlock Name="StatData" Text="-" FontSize="20" FontWeight="Bold" Foreground="#f3f8f7" Margin="0,4,0,2"/><TextBlock Name="StatDataSub" Text="ultima actualizare a ofertelor" Style="{StaticResource Muted}"/></StackPanel>
                  </DockPanel>
                </Border>
              </UniformGrid>

              <TextBlock Text="CE S-A SCHIMBAT LA ULTIMA ACTUALIZARE" Style="{StaticResource Sectiune}"/>
              <Border Style="{StaticResource Card}">
                <StackPanel>
                  <DockPanel Margin="0,0,0,10">
                    <Border Style="{StaticResource Badge}" Background="#12302b"><TextBlock Style="{StaticResource Icon}" Text="&#xE9D2;" FontSize="17" Foreground="#5eead4" HorizontalAlignment="Center"/></Border>
                    <StackPanel>
                      <TextBlock Name="RezumatTxt" Text="-" FontSize="20" FontWeight="Bold" Foreground="#f3f8f7"/>
                      <TextBlock Name="RezumatSub" Style="{StaticResource Muted}" Text="Ap&#x103;s&#x103; Actualizeaz&#x103; oferte ca s&#x103; vezi aici ce s-a schimbat."/>
                    </StackPanel>
                  </DockPanel>
                  <WrapPanel Name="RezumatMagazine"/>
                </StackPanel>
              </Border>

              <TextBlock Text="PA&#x218;II ZILNICI" Style="{StaticResource Sectiune}"/>
              <UniformGrid Columns="3">
                <Border Style="{StaticResource Card}" Margin="0,0,8,16">
                  <DockPanel LastChildFill="False">
                    <StackPanel DockPanel.Dock="Top">
                      <DockPanel Margin="0,0,0,10"><Border Style="{StaticResource Badge}" Background="#12302b"><TextBlock Text="1" FontSize="17" FontWeight="Bold" Foreground="#5eead4" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><TextBlock Text="Actualizeaz&#x103; ofertele" Style="{StaticResource H1}" VerticalAlignment="Center"/></DockPanel>
                      <TextBlock Style="{StaticResource Muted}" Text="Cite&#x219;te ofertele noi din magazinele partenere &#x219;i le salveaz&#x103; la tine. PC Garage se actualizeaz&#x103; separat, din Campanii PC Garage." Margin="0,0,0,14"/>
                    </StackPanel>
                    <Button Name="BActualizare" DockPanel.Dock="Bottom" Style="{StaticResource BtnVerde}" Margin="0" HorizontalAlignment="Stretch" Padding="16,12">
                      <StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Icon}" Text="&#xE72C;" Margin="0,0,8,0"/><TextBlock Text="Actualizeaz&#x103; oferte"/></StackPanel>
                    </Button>
                  </DockPanel>
                </Border>
                <Border Style="{StaticResource Card}" Margin="8,0,8,16">
                  <DockPanel LastChildFill="False">
                    <StackPanel DockPanel.Dock="Top">
                      <DockPanel Margin="0,0,0,10"><Border Style="{StaticResource Badge}" Background="#1a2140"><TextBlock Text="2" FontSize="17" FontWeight="Bold" Foreground="#93b4ff" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><TextBlock Text="Verific&#x103; local" Style="{StaticResource H1}" VerticalAlignment="Center"/></DockPanel>
                      <TextBlock Style="{StaticResource Muted}" Text="Vezi site-ul doar la tine, pe localhost:3100, cu ofertele reale din catalog. Nu e public." Margin="0,0,0,10"/>
                      <CheckBox Name="Demo" Content="Folose&#x219;te date DEMO (doar pentru teste)" IsChecked="False" Margin="0,0,0,14"/>
                    </StackPanel>
                    <Grid DockPanel.Dock="Bottom">
                      <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
                      <Button Name="BPreview" Style="{StaticResource BtnAlbastru}" Margin="0,0,8,0" Padding="16,12">
                        <StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Icon}" Text="&#xE890;" Margin="0,0,8,0"/><TextBlock Text="Previzualizare"/></StackPanel>
                      </Button>
                      <Button Name="BOprestePreview" Grid.Column="1" Style="{StaticResource BtnGri}" Margin="0" Padding="14,12" ToolTip="Opre&#x219;te previzualizarea">
                        <TextBlock Style="{StaticResource Icon}" Text="&#xE71A;"/>
                      </Button>
                    </Grid>
                  </DockPanel>
                </Border>
                <Border Style="{StaticResource Card}" Margin="8,0,0,16" BorderBrush="#4a1f28">
                  <DockPanel LastChildFill="False">
                    <StackPanel DockPanel.Dock="Top">
                      <DockPanel Margin="0,0,0,10"><Border Style="{StaticResource Badge}" Background="#3a1520"><TextBlock Text="3" FontSize="17" FontWeight="Bold" Foreground="#fb7185" HorizontalAlignment="Center" VerticalAlignment="Center"/></Border><TextBlock Text="Public&#x103; pe pretino.ro" Style="{StaticResource H1}" VerticalAlignment="Center"/></DockPanel>
                      <TextBlock Style="{StaticResource Muted}" Text="Ruleaz&#x103; testele, actualizeaz&#x103; pre&#x21B;urile, pune pe site versiunea de pe main, trimite paginile noi la Bing &#x219;i face backup. Fiecare pas apare sus, cu bif&#x103; sau eroare." Margin="0,0,0,14"/>
                    </StackPanel>
                    <Button Name="BLive" DockPanel.Dock="Bottom" Style="{StaticResource BtnRosu}" Margin="0" HorizontalAlignment="Stretch" Padding="16,12" FontSize="14">
                      <StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Icon}" Text="&#xE898;" Margin="0,0,8,0"/><TextBlock Text="PUBLIC&#x102; LIVE"/></StackPanel>
                    </Button>
                  </DockPanel>
                </Border>
              </UniformGrid>

              <TextBlock Text="UNELTE" Style="{StaticResource Sectiune}"/>
              <UniformGrid Columns="2">
                <Border Style="{StaticResource Card}" Margin="0,0,8,16">
                  <DockPanel>
                    <Button Name="BTeste" DockPanel.Dock="Right" Style="{StaticResource BtnGri}" Margin="12,0,0,0" VerticalAlignment="Center">
                      <StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Icon}" Text="&#xE73E;" Margin="0,0,8,0"/><TextBlock Text="Ruleaz&#x103; testele"/></StackPanel>
                    </Button>
                    <StackPanel><TextBlock Text="Teste" Style="{StaticResource H1}"/><TextBlock Style="{StaticResource Muted}" Text="Verific&#x103; dac&#x103; totul e &#xEE;n regul&#x103;. Rulez&#x103; automat &#x219;i la PUBLIC&#x102; LIVE."/></StackPanel>
                  </DockPanel>
                </Border>
                <Border Style="{StaticResource Card}" Margin="8,0,0,16">
                  <DockPanel>
                    <Button Name="BPartajare" DockPanel.Dock="Right" Style="{StaticResource BtnGri}" Margin="12,0,0,0" VerticalAlignment="Center">
                      <StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Icon}" Text="&#xE91B;" Margin="0,0,8,0"/><TextBlock Text="Creeaz&#x103; imagini"/></StackPanel>
                    </Button>
                    <StackPanel><TextBlock Text="Imagini pentru partajare" Style="{StaticResource H1}"/><TextBlock Style="{StaticResource Muted}" Text="Poze cu ofertele zilei + texte de postare (Telegram, TikTok, Instagram), &#xEE;n rapoarte\partajare. Nu posteaz&#x103; nimic."/></StackPanel>
                  </DockPanel>
                </Border>
                <Border Name="BackupCard" Style="{StaticResource Card}" Margin="0,0,8,16">
                  <DockPanel>
                    <StackPanel DockPanel.Dock="Right" Orientation="Horizontal" VerticalAlignment="Center" Margin="12,0,0,0">
                      <Button Name="BBackupFolder" Style="{StaticResource BtnGri}" Margin="0,0,8,0" Padding="12,10" ToolTip="Deschide folderul de backup de pe Google Drive"><TextBlock Style="{StaticResource Icon}" Text="&#xE838;"/></Button>
                      <Button Name="BBackup" Style="{StaticResource BtnGri}" Margin="0">
                        <StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Icon}" Text="&#xE753;" Margin="0,0,8,0"/><TextBlock Text="Backup acum"/></StackPanel>
                      </Button>
                    </StackPanel>
                    <StackPanel><TextBlock Text="Backup pe Google Drive" Style="{StaticResource H1}"/><TextBlock Name="BackupTxt" Style="{StaticResource Muted}" Text="Caut ultimul backup..."/></StackPanel>
                  </DockPanel>
                </Border>
                <Border Style="{StaticResource Card}" Margin="8,0,0,16">
                  <DockPanel>
                    <Button Name="BPanou" DockPanel.Dock="Right" Style="{StaticResource BtnGri}" Margin="12,0,0,0" VerticalAlignment="Center">
                      <StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Icon}" Text="&#xE8A7;" Margin="0,0,8,0"/><TextBlock Text="Deschide panoul"/></StackPanel>
                    </Button>
                    <StackPanel><TextBlock Text="Panou pretino.ro" Style="{StaticResource H1}"/><TextBlock Style="{StaticResource Muted}" Text="Mesaje contact@pretino.ro, vizite, vizitatori &#x219;i click-uri pe oferte (panou.pretino.ro)."/></StackPanel>
                  </DockPanel>
                </Border>
              </UniformGrid>
            </StackPanel>
          </ScrollViewer>

          <!-- Pagina MAGAZINE -->
          <ScrollViewer Name="PgMagazine" Grid.Row="1" VerticalScrollBarVisibility="Auto" Padding="28,10,28,0" Visibility="Collapsed">
            <StackPanel>
              <TextBlock Style="{StaticResource Muted}" Margin="2,0,0,14" Text="Butonul verde actualizeaz&#x103; doar magazinul respectiv. Sub nume vezi c&#xE2;nd a fost citit ultima dat&#x103;, dac&#x103; a mers &#x219;i c&#xE2;te oferte au ap&#x103;rut sau au disp&#x103;rut. Opre&#x219;te / Porne&#x219;te se vede pe site dup&#x103; urm&#x103;toarea PUBLIC&#x102; LIVE."/>
              <WrapPanel Name="PanouMagazine"/>
            </StackPanel>
          </ScrollViewer>

          <!-- Pagina CAMPANII -->
          <ScrollViewer Name="PgCampanii" Grid.Row="1" VerticalScrollBarVisibility="Auto" Padding="28,10,28,0" Visibility="Collapsed">
            <StackPanel>
              <Border Style="{StaticResource Card}">
                <StackPanel>
                  <TextBlock Text="Actualizare" Style="{StaticResource H1}" Margin="0,0,0,12"/>
                  <WrapPanel>
                    <Button Name="CActualizeaza" Style="{StaticResource BtnVerde}">
                      <StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Icon}" Text="&#xE72C;" Margin="0,0,8,0"/><TextBlock Text="Actualizeaz&#x103; campanii &#x219;i oferte"/></StackPanel>
                    </Button>
                    <Button Name="CCauta" Content="Doar caut&#x103; campanii" Style="{StaticResource BtnGri}"/>
                    <Button Name="CReia" Content="Reia verificarea &#xEE;ntrerupt&#x103;" Style="{StaticResource BtnGri}"/>
                    <Button Name="COpreste" Content="Opre&#x219;te" Style="{StaticResource BtnPortocaliu}"/>
                  </WrapPanel>
                  <DockPanel Margin="0,8,0,6">
                    <TextBlock Name="CProcent" DockPanel.Dock="Right" Text="" Foreground="#5eead4" FontWeight="SemiBold" Margin="12,0,0,0" VerticalAlignment="Center"/>
                    <ProgressBar Name="CBara" Style="{StaticResource Bara}" Minimum="0" Maximum="100" Value="0" VerticalAlignment="Center"/>
                  </DockPanel>
                  <TextBlock Name="CProgres" Style="{StaticResource Muted}" Margin="0,0,0,12" Text="Campanii: nicio verificare &#xEE;n aceast&#x103; sesiune."/>
                  <UniformGrid Columns="4" Margin="0,0,0,12">
                    <Border Style="{StaticResource Tile}" Margin="0,0,8,0"><StackPanel><TextBlock Name="CTPagini" Text="-" Style="{StaticResource TileNr}"/><TextBlock Text="pagini citite" Style="{StaticResource Muted}"/></StackPanel></Border>
                    <Border Style="{StaticResource Tile}" Margin="4,0,4,0"><StackPanel><TextBlock Name="CTProduse" Text="-" Style="{StaticResource TileNr}"/><TextBlock Text="produse citite" Style="{StaticResource Muted}"/></StackPanel></Border>
                    <Border Style="{StaticResource Tile}" Margin="4,0,4,0"><StackPanel><TextBlock Name="CTCampanii" Text="-" Style="{StaticResource TileNr}"/><TextBlock Text="campanii noi / actualizate" Style="{StaticResource Muted}"/></StackPanel></Border>
                    <Border Style="{StaticResource Tile}" Margin="8,0,0,0"><StackPanel><TextBlock Name="CTErori" Text="-" Style="{StaticResource TileNr}"/><TextBlock Text="erori" Style="{StaticResource Muted}"/></StackPanel></Border>
                  </UniformGrid>
                  <WrapPanel>
                    <Button Name="CVerifica" Style="{StaticResource BtnGri}" ToolTip="Dac&#x103; PC Garage cere verificare anti-bot">
                      <StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Icon}" Text="&#xE83D;" Margin="0,0,8,0"/><TextBlock Text="Deschide Chrome pentru verificare"/></StackPanel>
                    </Button>
                    <Button Name="CRaport" Style="{StaticResource BtnGri}">
                      <StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Icon}" Text="&#xE8A5;" Margin="0,0,8,0"/><TextBlock Text="Ultimul raport"/></StackPanel>
                    </Button>
                  </WrapPanel>
                </StackPanel>
              </Border>
              <Grid>
                <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
                <Border Style="{StaticResource Card}" Margin="0,0,8,16">
                  <DockPanel><TextBlock DockPanel.Dock="Top" Text="Surse configurate" Style="{StaticResource H1}" Margin="0,0,0,10"/><Border CornerRadius="9" Background="#0b1413" BorderBrush="#243633" BorderThickness="1" Padding="2"><ListBox Name="CSurse" Height="190" HorizontalContentAlignment="Stretch" ScrollViewer.HorizontalScrollBarVisibility="Disabled"/></Border></DockPanel>
                </Border>
                <Border Grid.Column="1" Style="{StaticResource Card}" Margin="8,0,0,16">
                  <DockPanel><TextBlock DockPanel.Dock="Top" Text="Campanii g&#x103;site" Style="{StaticResource H1}" Margin="0,0,0,10"/><Border CornerRadius="9" Background="#0b1413" BorderBrush="#243633" BorderThickness="1" Padding="2"><ListBox Name="CCampanii" Height="190" HorizontalContentAlignment="Stretch" ScrollViewer.HorizontalScrollBarVisibility="Disabled"/></Border></DockPanel>
                </Border>
              </Grid>
              <Border Style="{StaticResource Card}">
                <StackPanel>
                  <TextBlock Text="Surs&#x103; sau campanie nou&#x103;" Style="{StaticResource H1}" Margin="0,0,0,10"/>
                  <Grid Margin="0,0,0,10">
                    <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="200"/></Grid.ColumnDefinitions>
                    <StackPanel Margin="0,0,10,0"><TextBlock Text="Adres&#x103; pe pcgarage.ro" Style="{StaticResource Muted}" Margin="0,0,0,4"/><TextBox Name="CUrl"/></StackPanel>
                    <StackPanel Grid.Column="1"><TextBlock Text="Titlu (op&#x21B;ional)" Style="{StaticResource Muted}" Margin="0,0,0,4"/><TextBox Name="CTitlu"/></StackPanel>
                  </Grid>
                  <WrapPanel>
                    <Button Name="CAdauga" Content="Adaug&#x103; surs&#x103;" Style="{StaticResource BtnVerde}"/>
                    <Button Name="CManual" Content="Adaug&#x103; campanie manual" Style="{StaticResource BtnVerde}"/>
                    <Button Name="CComuta" Content="Activeaz&#x103; / Dezactiveaz&#x103; sursa" Style="{StaticResource BtnGri}"/>
                    <Button Name="CDeschide" Content="Deschide pagina oficial&#x103;" Style="{StaticResource BtnGri}"/>
                    <Button Name="CSterge" Content="&#x218;terge sursa" Style="{StaticResource BtnRosu}"/>
                  </WrapPanel>
                  <TextBlock Text="Detalii campanie selectat&#x103;" Style="{StaticResource Muted}" Margin="0,6,0,4"/>
                  <TextBox Name="CDetalii" Height="96" IsReadOnly="True" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto"/>
                </StackPanel>
              </Border>
            </StackPanel>
          </ScrollViewer>

          <!-- Pagina SEO -->
          <ScrollViewer Name="PgSeo" Grid.Row="1" VerticalScrollBarVisibility="Auto" Padding="28,10,28,0" Visibility="Collapsed">
            <StackPanel>
              <Border Style="{StaticResource Card}">
                <StackPanel>
                  <TextBlock Text="Verific&#x103; &#x219;i trimite (pe site-ul LIVE)" Style="{StaticResource H1}"/>
                  <TextBlock Style="{StaticResource Muted}" Margin="0,0,0,14" Text="Nu modific&#x103; site-ul &#x219;i nu public&#x103; nimic. Rezultatele se p&#x103;streaz&#x103; mai jos, ca s&#x103; vezi dac&#x103; site-ul se &#xEE;mbun&#x103;t&#x103;&#x21B;e&#x219;te."/>
                  <WrapPanel>
                    <Button Name="STot" Style="{StaticResource BtnVerde}" Padding="18,12">
                      <StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Icon}" Text="&#xE768;" Margin="0,0,8,0"/><TextBlock Text="F&#x103; tot (verific&#x103; + Bing + vitez&#x103;)"/></StackPanel>
                    </Button>
                    <Button Name="SVerifica" Content="Verific&#x103; site-ul live" Style="{StaticResource BtnGri}" Padding="16,12"/>
                    <Button Name="STrimite" Content="Trimite paginile noi la Bing" Style="{StaticResource BtnGri}" Padding="16,12"/>
                    <Button Name="SViteza" Content="M&#x103;soar&#x103; viteza (mobil)" Style="{StaticResource BtnGri}" Padding="16,12"/>
                    <Button Name="SNoi" Content="Arat&#x103; paginile noi netrimise" Style="{StaticResource BtnGri}" Padding="16,12"/>
                    <Button Name="SOpreste" Content="Opre&#x219;te" Style="{StaticResource BtnPortocaliu}" Padding="16,12" IsEnabled="False"/>
                  </WrapPanel>
                  <TextBlock Name="SeoBing" Style="{StaticResource Muted}" Margin="0,6,0,0" Text="Ultima trimitere la Bing: -"/>
                </StackPanel>
              </Border>
              <Border Style="{StaticResource Card}">
                <StackPanel>
                  <DockPanel><TextBlock Name="SeoVitezaData" DockPanel.Dock="Right" Style="{StaticResource Muted}" VerticalAlignment="Center"/><TextBlock Text="Viteza pe mobil (ultima m&#x103;sur&#x103;toare)" Style="{StaticResource H1}"/></DockPanel>
                  <TextBlock Style="{StaticResource Muted}" Margin="0,0,0,12" Text="Scor 90-100 = foarte bun, 50-89 = de &#xEE;mbun&#x103;t&#x103;&#x21B;it, sub 50 = slab. S&#x103;geata arat&#x103; diferen&#x21B;a fa&#x21B;&#x103; de m&#x103;sur&#x103;toarea anterioar&#x103;."/>
                  <WrapPanel Name="SeoViteza"><TextBlock Style="{StaticResource Muted}" Text="&#xCE;nc&#x103; nu ai m&#x103;surat viteza. Apas&#x103; M&#x103;soar&#x103; viteza (mobil)."/></WrapPanel>
                </StackPanel>
              </Border>
              <Border Style="{StaticResource Card}">
                <StackPanel>
                  <TextBlock Text="Istoric" Style="{StaticResource H1}" Margin="0,0,0,10"/>
                  <StackPanel Name="SeoIstoric"><TextBlock Style="{StaticResource Muted}" Text="Nicio verificare salvat&#x103; &#xEE;nc&#x103;."/></StackPanel>
                </StackPanel>
              </Border>
              <Border Style="{StaticResource Card}">
                <StackPanel>
                  <TextBlock Text="Pagini utile" Style="{StaticResource H1}"/>
                  <TextBlock Style="{StaticResource Muted}" Margin="0,0,0,14" Text="Google nu permite trimitere automat&#x103; f&#x103;r&#x103; cont conectat; butoanele deschid direct paginile potrivite. Sitemap: https://pretino.ro/sitemap.xml"/>
                  <WrapPanel>
                    <Button Name="SGSitemap" Content="Google: Sitemaps" Style="{StaticResource BtnGri}"/>
                    <Button Name="SGInspect" Content="Google: Inspectare adres&#x103;" Style="{StaticResource BtnGri}"/>
                    <Button Name="SGPerf" Content="Google: Performan&#x21B;&#x103;" Style="{StaticResource BtnGri}"/>
                    <Button Name="SRich" Content="Test rezultate &#xEE;mbog&#x103;&#x21B;ite" Style="{StaticResource BtnGri}"/>
                    <Button Name="SBing" Content="Bing Webmaster" Style="{StaticResource BtnGri}"/>
                    <Button Name="SPageSpeed" Content="PageSpeed (site)" Style="{StaticResource BtnGri}"/>
                  </WrapPanel>
                </StackPanel>
              </Border>
            </StackPanel>
          </ScrollViewer>
        </Grid>

        <!-- ===== Jurnal ===== -->
        <Border Grid.Row="2" Margin="28,0,28,20" Background="#0b1413" BorderBrush="#1c2d2a" BorderThickness="1" CornerRadius="12" Padding="14,10">
          <DockPanel>
            <DockPanel DockPanel.Dock="Top">
              <StackPanel DockPanel.Dock="Right" Orientation="Horizontal">
                <CheckBox Name="JErori" Content="Doar erori" VerticalAlignment="Center" Margin="0,0,12,0" FontSize="12"/>
                <Button Name="BJurnalFolder" Content="Folder jurnale" Style="{StaticResource BtnGri}" Padding="12,4" Margin="0,0,8,0" FontSize="12"/>
                <Button Name="BJurnal" Content="Ascunde" Style="{StaticResource BtnGri}" Padding="12,4" Margin="0" FontSize="12"/>
              </StackPanel>
              <StackPanel Orientation="Horizontal" VerticalAlignment="Center"><TextBlock Style="{StaticResource Icon}" Text="&#xE9D9;" Foreground="#5eead4" Margin="0,0,8,0"/><TextBlock Text="Jurnal - ce face programul acum" Foreground="#8ba29e" FontWeight="SemiBold"/><TextBlock Name="JurnalSursa" Foreground="#5f7a75" FontSize="11" Margin="10,0,0,0" VerticalAlignment="Center"/></StackPanel>
            </DockPanel>
            <RichTextBox Name="Jurnal" Height="150" Margin="0,10,0,0" IsReadOnly="True" FontFamily="Consolas" FontSize="12" Foreground="#b9cbc7" Background="#081010" BorderThickness="0" VerticalScrollBarVisibility="Auto" IsDocumentEnabled="False">
              <RichTextBox.Resources><Style TargetType="Paragraph"><Setter Property="Margin" Value="0"/></Style></RichTextBox.Resources>
            </RichTextBox>
          </DockPanel>
        </Border>
      </Grid>
    </Grid>
  </Border>
</Window>
"@
try {
  $win = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))
} catch {
  # Plasa de siguranta: daca interfata nu se poate incarca, descarca ultima versiune a proiectului ca sa se poata repara
  $eroare = "$_"
  try { ("{0}  {1}" -f (Get-Date), $eroare) | Out-File (Join-Path $LogDir 'eroare-program.txt') -Append -Encoding UTF8 } catch {}
  try { Push-Location $Root; git pull --rebase --autostash -q 2>$null; Pop-Location } catch { Pop-Location }
  [void][System.Windows.MessageBox]::Show("Interfata programului nu s-a putut incarca.`n`nAm descarcat ultima versiune a proiectului. Inchide si porneste programul din nou.`nDaca apare din nou, trimite captura acestui mesaj:`n`n$eroare", 'Pretino - eroare interfata', 'OK', 'Error')
  exit 1
}

$c = @{}
foreach ($n in 'Stare','StareBox','StareDot','Progres','PasiPanel','BOpreste','PanouMagazine','Demo','BPreview','BOprestePreview','BActualizare','BTeste','BPartajare','BLive','BProgram','BSite','BScurtatura',
  'RezumatTxt','RezumatSub','RezumatMagazine','BackupTxt','BBackup','BBackupFolder','BPanou',
  'Jurnal','BJurnal','BJurnalFolder','JErori','JurnalSursa','Radacina','BMin','BMax','BClose','TitluPagina','SubtitluPagina','NavAcasa','NavMagazine','NavCampanii','NavSeo','PgAcasa','PgMagazine','PgCampanii','PgSeo',
  'StatOferte','StatMagazine','StatData','StatDataSub',
  'CCauta','CActualizeaza','COpreste','CReia','CRaport','CVerifica','CProgres','CBara','CProcent','CTPagini','CTProduse','CTCampanii','CTErori','CSurse','CCampanii','CUrl','CTitlu','CAdauga','CManual','CComuta','CSterge','CDeschide','CDetalii',
  'STot','SVerifica','STrimite','SViteza','SNoi','SOpreste','SeoBing','SeoViteza','SeoVitezaData','SeoIstoric','SGSitemap','SGInspect','SGPerf','SRich','SBing','SPageSpeed') { $c[$n] = $win.FindName($n) }
$Pensula = New-Object System.Windows.Media.BrushConverter
function Brush($hex) { return $Pensula.ConvertFromString($hex) }
function Read-Json($f) { if (Test-Path $f) { try { return ([System.IO.File]::ReadAllText($f, [System.Text.Encoding]::UTF8) | ConvertFrom-Json) } catch { return $null } } return $null }
function Th($l, $t, $r, $b) { return [System.Windows.Thickness]::new($l, $t, $r, $b) }
function Get-Prop($obj, $nume) { if ($null -eq $obj) { return $null }; $p = $obj.PSObject.Properties[$nume]; if ($p) { return $p.Value }; return $null }
function Get-Data($iso) { try { return ([DateTimeOffset]::Parse("$iso")).LocalDateTime } catch { return $null } }
function Format-Vechime($d) {
  if (-not $d) { return 'necunoscut' }
  $m = ((Get-Date) - $d).TotalMinutes
  if ($m -lt 2) { return 'acum un minut' }
  if ($m -lt 60) { return "acum $([int]$m) minute" }
  if ($m -lt 48 * 60) { return "acum $([int]($m / 60)) ore" }
  return "acum $([int]($m / 1440)) zile"
}
$MINUS = [string][char]0x2212
$PUNCT = ' ' + [string][char]0x00B7 + ' '
function New-Text($text, $culoare = '#8ba29e', $marime = 13, $gros = $false) {
  $t = New-Object System.Windows.Controls.TextBlock; $t.Text = "$text"; $t.Foreground = Brush $culoare; $t.FontSize = $marime; $t.TextWrapping = 'Wrap'
  if ($gros) { $t.FontWeight = 'SemiBold' }
  return $t
}
function New-Pastila($text, $fundal, $culoare) {
  $b = New-Object System.Windows.Controls.Border; $b.CornerRadius = [System.Windows.CornerRadius]::new(6); $b.Padding = Th 8 2 8 2; $b.Background = Brush $fundal; $b.VerticalAlignment = 'Center'
  $t = New-Object System.Windows.Controls.TextBlock; $t.Text = "$text"; $t.FontSize = 11; $t.FontWeight = 'Bold'; $t.Foreground = Brush $culoare
  $b.Child = $t; return $b
}

# ---------- Fereastra: iconita, butoane minimizare / marire / inchidere ----------
function New-IconBitmap($marime) {
  $dv = New-Object System.Windows.Media.DrawingVisual
  $dc = $dv.RenderOpen(); $dc.DrawImage($win.FindResource('IconImg'), (New-Object System.Windows.Rect 0, 0, $marime, $marime)); $dc.Close()
  $bmp = New-Object System.Windows.Media.Imaging.RenderTargetBitmap $marime, $marime, 96, 96, ([System.Windows.Media.PixelFormats]::Pbgra32)
  $bmp.Render($dv)
  return $bmp
}
# Fisier .ico (PNG in container ICO) folosit de scurtatura de pe Desktop si de notificarile Windows
function Save-IconFile($marime = 256) {
  New-Item -ItemType Directory -Force -Path $LocalDir | Out-Null
  $ico = Join-Path $LocalDir ("pretino-{0}.ico" -f $marime)
  $enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder
  $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create((New-IconBitmap $marime)))
  $ms = New-Object System.IO.MemoryStream; $enc.Save($ms); $png = $ms.ToArray(); $ms.Dispose()
  $fs = [System.IO.File]::Create($ico); $bw = New-Object System.IO.BinaryWriter $fs
  $dim = if ($marime -ge 256) { 0 } else { $marime }
  $bw.Write([uint16]0); $bw.Write([uint16]1); $bw.Write([uint16]1)
  $bw.Write([byte]$dim); $bw.Write([byte]$dim); $bw.Write([byte]0); $bw.Write([byte]0)
  $bw.Write([uint16]1); $bw.Write([uint16]32); $bw.Write([uint32]$png.Length); $bw.Write([uint32]22); $bw.Write($png)
  $bw.Close()
  return $ico
}
try { $win.Icon = (New-IconBitmap 64) } catch {}
$c.BMin.Add_Click({ $win.WindowState = 'Minimized' })
$c.BMax.Add_Click({ if ($win.WindowState -eq 'Maximized') { $win.WindowState = 'Normal' } else { $win.WindowState = 'Maximized' } })
$c.BClose.Add_Click({ $win.Close() })
$win.Add_StateChanged({
  if ($win.WindowState -eq 'Maximized') { $c.Radacina.Margin = Th 7 7 7 7; $c.Radacina.BorderThickness = Th 0 0 0 0; $c.BMax.Content = [string][char]0xE923 }
  else { $c.Radacina.Margin = Th 0 0 0 0; $c.Radacina.BorderThickness = Th 1 1 1 1; $c.BMax.Content = [string][char]0xE922 }
})

# ---------- Notificari Windows (cand o sarcina lunga se termina si fereastra e minimizata sau in spate) ----------
$script:Tava = $null
try {
  $script:Tava = New-Object System.Windows.Forms.NotifyIcon
  try {
    # iconita Pretino (desenata din logo) transformata in iconita Windows Forms
    $enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder
    $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create((New-IconBitmap 32)))
    $ms = New-Object System.IO.MemoryStream; $enc.Save($ms); $ms.Position = 0
    $bmpTava = New-Object System.Drawing.Bitmap $ms
    $script:Tava.Icon = [System.Drawing.Icon]::FromHandle($bmpTava.GetHicon())
  } catch { $script:Tava.Icon = [System.Drawing.SystemIcons]::Information }
  $script:Tava.Text = 'Pretino'
  $script:Tava.Add_BalloonTipClicked({ $win.WindowState = 'Normal'; [void]$win.Activate() })
  $script:Tava.Add_MouseClick({ $win.WindowState = 'Normal'; [void]$win.Activate() })
} catch { $script:Tava = $null }
function Show-Notificare($titlu, $text, $eroare = $false) {
  if ($win.IsActive -and $win.WindowState -ne 'Minimized') { return }
  if (-not $script:Tava) { return }
  try {
    $script:Tava.Visible = $true
    $tip = if ($eroare) { [System.Windows.Forms.ToolTipIcon]::Error } else { [System.Windows.Forms.ToolTipIcon]::Info }
    $script:Tava.ShowBalloonTip(8000, $titlu, $text, $tip)
  } catch {}
}

# ---------- Navigare intre pagini (titlul si descrierea vin din Tag-ul butonului din meniu) ----------
function Show-Pagina($nav) {
  foreach ($p in 'PgAcasa','PgMagazine','PgCampanii','PgSeo') { $c[$p].Visibility = 'Collapsed' }
  $c['Pg' + $nav.Name.Substring(3)].Visibility = 'Visible'
  $t = "$($nav.Tag)".Split('|')
  $c.TitluPagina.Text = $t[0]; $c.SubtitluPagina.Text = $t[1]
}
foreach ($n in 'NavAcasa','NavMagazine','NavCampanii','NavSeo') { $c[$n].Add_Checked({ param($s, $e) Show-Pagina $s }) }
$c.BSite.Add_Click({ Start-Process 'https://pretino.ro' })
$c.BPanou.Add_Click({ Start-Process 'https://panou.pretino.ro' })

# Scurtatura pe Desktop: porneste programul direct prin wscript (fara nicio fereastra CMD), cu iconita Pretino
$c.BScurtatura.Add_Click({
  try {
    $ico = Save-IconFile 256
    $sh = New-Object -ComObject WScript.Shell
    $lnk = $sh.CreateShortcut((Join-Path ([Environment]::GetFolderPath('Desktop')) 'Pretino.lnk'))
    $lnk.TargetPath = Join-Path $env:WINDIR 'System32\wscript.exe'
    $lnk.Arguments = "//nologo `"$(Join-Path $PSScriptRoot 'Porneste-ascuns.vbs')`""
    $lnk.WorkingDirectory = $Root
    $lnk.IconLocation = "$ico,0"
    $lnk.Description = 'Pretino - panou de administrare'
    $lnk.Save()
    $c.Stare.Text = 'Scurtatura Pretino a fost pusa pe Desktop (porneste programul fara nicio fereastra CMD).'
  } catch { $c.Stare.Text = "Nu am putut crea scurtatura: $_" }
})

# ---------- Jurnal: colorat (rosu = eroare, verde = OK), filtru "Doar erori", folderul cu jurnale ----------
$ReEroare = 'EROARE|PROBLEMA|OPRIT:|E\u0218EC|ESEC |eroare|esuat|\berror\b|Error:|failed|fatal:|exception'
$ReBun = '^\s*(OK\b|Verificat|Backup salvat|Program actualizat|Toate testele au trecut)|cu succes'
function Read-Log($f) {
  try {
    $fs = [System.IO.File]::Open($f, 'Open', 'Read', 'ReadWrite')
    $sr = New-Object System.IO.StreamReader($fs, [System.Text.Encoding]::UTF8)
    $t = $sr.ReadToEnd(); $sr.Close(); return $t
  } catch { return $null }
}
function Show-JurnalText($text) {
  $doc = New-Object System.Windows.Documents.FlowDocument
  $doc.PagePadding = Th 0 0 0 0
  $par = New-Object System.Windows.Documents.Paragraph
  $linii = @("$text" -split "`r?`n")
  if ($script:JurnalFiltru) { $linii = @($linii | Where-Object { $_ -match $ReEroare -and $_ -notmatch '^\s*OK\b' }); if (-not $linii.Count) { $linii = @('(nicio eroare in acest jurnal)') } }
  if ($linii.Count -gt 600) { $linii = $linii[($linii.Count - 600)..($linii.Count - 1)] }
  $prima = $true
  foreach ($l in $linii) {
    if (-not $prima) { $par.Inlines.Add((New-Object System.Windows.Documents.LineBreak)) }
    $prima = $false
    $r = New-Object System.Windows.Documents.Run $l
    if ($l -match '^=====') { $r.Foreground = Brush '#93b4ff'; $r.FontWeight = 'Bold' }
    elseif ($l -match '^\s*OK\b') { $r.Foreground = Brush '#5eead4' }
    elseif ($l -match $ReEroare) { $r.Foreground = Brush '#fb7185' }
    elseif ($l -match $ReBun) { $r.Foreground = Brush '#5eead4' }
    $par.Inlines.Add($r)
  }
  $doc.Blocks.Add($par)
  $c.Jurnal.Document = $doc
  $c.Jurnal.ScrollToEnd()
}
function Update-Jurnal {
  if (-not $script:LogFile) { return }
  $c.JurnalSursa.Text = Split-Path $script:LogFile -Leaf
  if (-not (Test-Path $script:LogFile)) { return }
  $lung = (Get-Item $script:LogFile).Length
  if ($lung -eq $script:JurnalLung) { return }
  $t = Read-Log $script:LogFile
  if ($null -eq $t) { return }
  $script:JurnalLung = $lung
  Show-JurnalText $t
}
$c.BJurnal.Add_Click({
  if ($c.Jurnal.Visibility -eq 'Visible') { $c.Jurnal.Visibility = 'Collapsed'; $c.BJurnal.Content = 'Arata' }
  else { $c.Jurnal.Visibility = 'Visible'; $c.BJurnal.Content = 'Ascunde' }
})
$c.JErori.Add_Click({ $script:JurnalFiltru = [bool]$c.JErori.IsChecked; $script:JurnalLung = -1; Update-Jurnal })
$c.BJurnalFolder.Add_Click({ Start-Process explorer.exe $LogDir })

# Mesaj pe intelesul tau din jurnalul unei sarcini care a dat eroare
function Get-MesajEroare($numePas, $cod) {
  $t = "$(Read-Log $script:LogFile)"
  $pref = "Eroare la pasul '$numePas'"
  if ($t -match 'OPRIT: ([^\r\n]+)') { return "${pref}: $($Matches[1])" }
  if ($t -match "'bun' is not recognized|'bun' nu este recunoscut|bun: command not found") { return "${pref}: lipseste Bun pe acest PC. Ruleaza din nou Instaleaza-Pretino.bat." }
  if ($t -match "nu pot contacta GitHub|Could not resolve host|unable to access 'https://github") { return "${pref}: nu am putut contacta GitHub. Verifica internetul si incearca din nou." }
  if ($t -match 'ENOTFOUND|ECONNREFUSED|ECONNRESET|ETIMEDOUT|fetch failed|getaddrinfo|Unable to connect|TimeoutError|The operation timed out') { return "${pref}: nu e conexiune la internet sau site-ul nu raspunde. Incearca din nou peste cateva minute." }
  if ($t -match 'EBUSY|EPERM|being used by another process|resource busy') { return "${pref}: un fisier e folosit de alt program (previzualizarea, un editor sau Explorer). Inchide-l si incearca din nou." }
  if ($t -match 'lipsesc CLOUDFLARE|CLOUDFLARE_API_TOKEN') { return "${pref}: lipsesc datele Cloudflare din %LOCALAPPDATA%\Pretino\secrete.env." }
  if ($t -match 'conflict|CONFLICT|Merge conflict|rebase') { return "${pref}: Git nu a putut uni modificarile automat. Trimite jurnalul lui Claude." }
  $esec = @("$t" -split "`r?`n" | Where-Object { $_ -match '^(E\u0218EC|ESEC) ' })
  $crash = @(); if ("$numePas" -match 'test') { $crash = @("$t" -split "`r?`n" | Where-Object { $_ -match '^(TypeError|ReferenceError|SyntaxError|RangeError|Error):' } | Select-Object -First 1) }
  $dupa = if ($crash.Count) { " Apoi testele s-au oprit singure ($($crash[0].Trim())), deci restul nu au rulat." } else { '' }
  if ($esec.Count) { $prim = ($esec[0] -replace '^(E\u0218EC|ESEC)\s+','').Trim(); if ($prim.Length -gt 200) { $prim = $prim.Substring(0, 200) + '...' }; return "${pref}: $($esec.Count) teste au esuat. Primul: $prim$dupa" }
  if ($crash.Count) { return "${pref}: testele s-au oprit cu o eroare de cod ($($crash[0].Trim())). Trimite jurnalul lui Claude." }
  $ultima = @("$t" -split "`r?`n" | Where-Object { $_ -match $ReEroare -and $_ -notmatch '^\s*OK\b' } | Select-Object -Last 1)
  if ($ultima.Count -and $ultima[0].Trim()) { $u = $ultima[0].Trim(); if ($u.Length -gt 220) { $u = $u.Substring(0, 220) + '...' }; return "${pref}: $u" }
  return "${pref} (cod $cod). Vezi jurnalul de jos."
}

# ---------- Sarcini: unul sau mai multi pasi rulati pe rand, in fundal (fereastra nu ingheata) ----------
# Pas = @{ n = 'nume afisat'; cmd = 'comanda'; optional = $true (eroarea nu opreste restul); intreaba = 'intrebare la eroare' }
function Test-Ocupat { return [bool]($script:InSarcina -or ($script:ProcC -and -not $script:ProcC.HasExited) -or ($script:ProcPull -and -not $script:ProcPull.HasExited)) }
function Show-Pasi {
  $c.PasiPanel.Children.Clear()
  if (@($script:Pasi).Count -le 1) { $c.PasiPanel.Visibility = 'Collapsed'; return }
  $c.PasiPanel.Visibility = 'Visible'
  $i = 0
  foreach ($p in $script:Pasi) {
    $i++
    $st = $p['stare']
    $ico = [string][char]0xEA3A; $col = '#5f7a75'
    switch ($st) {
      'ruleaza' { $ico = [string][char]0xE895; $col = '#93b4ff' }
      'ok' { $ico = [string][char]0xE73E; $col = '#5eead4' }
      'avertisment' { $ico = [string][char]0xE7BA; $col = '#fbbf24' }
      'eroare' { $ico = [string][char]0xE711; $col = '#fb7185' }
      'oprit' { $ico = [string][char]0xE71A; $col = '#fb923c' }
      'sarit' { $ico = [string][char]0xE738; $col = '#5f7a75' }
    }
    $sp = New-Object System.Windows.Controls.StackPanel; $sp.Orientation = 'Horizontal'; $sp.Margin = Th 0 0 16 4
    $ic = New-Object System.Windows.Controls.TextBlock; $ic.FontFamily = 'Segoe MDL2 Assets'; $ic.Text = $ico; $ic.Foreground = Brush $col; $ic.VerticalAlignment = 'Center'; $ic.Margin = Th 0 0 6 0
    [void]$sp.Children.Add($ic)
    [void]$sp.Children.Add((New-Text "$i. $($p['n'])" $(if ($st -eq 'asteapta' -or $st -eq 'sarit') { '#5f7a75' } else { '#dbe6e4' }) 12 ($st -eq 'ruleaza')))
    [void]$c.PasiPanel.Children.Add($sp)
  }
}
function Start-Pasi($nume, $pasi, $laFinal = $null) {
  if (Test-Ocupat) { $c.Stare.Text = 'Asteapta sa se termine ce ruleaza acum (sau apasa Opreste).'; return }
  $script:LogFile = Join-Path $LogDir ("{0}-{1}.txt" -f $nume, (Get-Date -Format 'yyyyMMdd-HHmmss'))
  $script:JurnalLung = -1
  $script:NumeSarcina = $nume
  $script:Pasi = @($pasi | ForEach-Object { $_['stare'] = 'asteapta'; $_ })
  $script:IdxPas = -1; $script:LaFinal = $laFinal; $script:Oprit = $false; $script:Avertismente = 0
  $script:InSarcina = $true
  Update-Butoane
  Start-PasUrmator
}
function Start-PasUrmator {
  $script:IdxPas++
  if ($script:IdxPas -ge $script:Pasi.Count) { Stop-Sarcina 'ok'; return }
  $p = $script:Pasi[$script:IdxPas]; $p['stare'] = 'ruleaza'
  $c.Stare.Text = if ($script:Pasi.Count -gt 1) { "Ruleaza: $($p['n']) (pasul $($script:IdxPas + 1) din $($script:Pasi.Count))..." } else { "Ruleaza: $($p['n'])..." }
  try { Add-Content -Path $script:LogFile -Value ("===== {0} ({1}) =====" -f $p['n'], (Get-Date -Format 'HH:mm:ss')) -Encoding ASCII } catch {}
  $script:Proc = Start-Process -FilePath 'cmd.exe' -ArgumentList "/c cd /d `"$Root`" && ( $($p['cmd']) ) >> `"$script:LogFile`" 2>&1" -WindowStyle Hidden -PassThru
  $null = $script:Proc.Handle   # pastreaza handle-ul ca ExitCode sa fie citit corect la final
  Show-Pasi
}
function Stop-Sarcina($rezultat) {
  $script:InSarcina = $false
  $p = if ($script:IdxPas -ge 0 -and $script:IdxPas -lt $script:Pasi.Count) { $script:Pasi[$script:IdxPas] } else { $null }
  $cod = if ($script:Proc) { $script:Proc.ExitCode } else { 0 }
  $script:Proc = $null
  foreach ($x in $script:Pasi) { if ($x['stare'] -eq 'asteapta') { $x['stare'] = 'sarit' } }
  $nume = $script:NumeSarcina
  if ($rezultat -eq 'ok') {
    $c.Stare.Text = if ($script:Avertismente) { "Terminat, cu $($script:Avertismente) avertismente (pasii marcati cu galben; vezi jurnalul)." } else { 'Terminat cu succes.' }
  } elseif ($rezultat -eq 'oprit') { $c.Stare.Text = 'Oprit de tine.' }
  else { $c.Stare.Text = Get-MesajEroare $p['n'] $cod }
  Show-Pasi
  Load-Stats; Load-PanouMagazine; Load-Seo
  if ($rezultat -eq 'ok' -and $script:LaFinal) { try { & $script:LaFinal } catch { $c.Stare.Text = "Terminat, dar pasul de final a dat eroare: $_" } }
  $script:LaFinal = $null
  Update-Butoane
  if ($rezultat -eq 'ok') { Show-Notificare 'Pretino' ("Terminat: {0}. {1}" -f $nume, $c.Stare.Text) }
  elseif ($rezultat -eq 'eroare') { Show-Notificare 'Pretino - eroare' $c.Stare.Text $true }
}
function Stop-Curent {
  if ($script:InSarcina -and $script:Proc -and -not $script:Proc.HasExited) {
    $script:Oprit = $true
    & taskkill /PID $script:Proc.Id /T /F | Out-Null
    $c.Stare.Text = 'Opresc...'
  } elseif ($script:ProcC -and -not $script:ProcC.HasExited) { Stop-Campanii }
}
$c.BOpreste.Add_Click({ Stop-Curent })
$c.SOpreste.Add_Click({ Stop-Curent })

# Butoanele care pornesc ceva sunt blocate cat ruleaza orice alta sarcina (inclusiv campaniile): doua procese nu scriu niciodata catalogul in acelasi timp
$ButoaneSarcini = 'BPreview','BActualizare','BTeste','BPartajare','BLive','BProgram','BBackup','STot','SVerifica','STrimite','SViteza','SNoi','CCauta','CActualizeaza','CReia','CVerifica','CAdauga','CManual','CComuta','CSterge'
function Update-Butoane {
  $ocupat = Test-Ocupat
  foreach ($n in $ButoaneSarcini) { $c[$n].IsEnabled = -not $ocupat }
  foreach ($b in $c.PanouMagazine.Children) { $b.IsEnabled = -not $ocupat }
  $campanii = [bool]($script:ProcC -and -not $script:ProcC.HasExited)
  $c.SOpreste.IsEnabled = $script:InSarcina
  $c.COpreste.IsEnabled = $campanii
  $c.BOpreste.Visibility = if ($ocupat) { 'Visible' } else { 'Collapsed' }
}

function Set-CuloareStare {
  $t = "$($c.Stare.Text)"
  $col = '#16a34a'
  if ($t -match 'Oprit') { $col = '#ea580c' }
  elseif ($t -match 'eroare|esuat|invalid|esuat') { $col = '#dc2626' }
  elseif ($t -match 'ASTEPT|Alege|avertisment|Asteapta|versiune noua') { $col = '#ea580c' }
  elseif ($t -match 'Ruleaza|ruleaza|Opresc|pornita') { $col = '#3b82f6' }
  $b = Brush $col
  $c.StareBox.BorderBrush = $b; $c.StareDot.Fill = $b
  $c.Progres.Visibility = if (Test-Ocupat) { 'Visible' } else { 'Hidden' }
}

# ---------- Acasa: statistici, rezumatul ultimei actualizari, backup ----------
$script:NumeMagazine = @{}
function Load-Stats {
  try {
    $mag = Read-Json (Join-Path $Root 'data\magazine.json')
    if ($mag) { foreach ($m in $mag) { $script:NumeMagazine["$($m.id)"] = "$($m.nume)" }; $c.StatMagazine.Text = "$(@($mag | Where-Object { $_.activ -and $_.sursa }).Count)" }
    $f = Join-Path $Root 'data\oferte.json'
    if (Test-Path $f) {
      $txt = [System.IO.File]::ReadAllText($f)
      $script:NrPeMagazin = @{}; $tot = 0
      foreach ($mm in [regex]::Matches($txt, '"magazin"\s*:\s*"([^"]+)"')) { $k = $mm.Groups[1].Value; $script:NrPeMagazin[$k] = 1 + [int]$script:NrPeMagazin[$k]; $tot++ }
      $c.StatOferte.Text = ('{0:N0}' -f $tot)
    }
    $a = Read-Json (Join-Path $Root 'data\actualizat.json')
    if ($a -and $a.la) {
      $d = Get-Data $a.la
      $c.StatData.Text = $d.ToString('dd.MM.yyyy  HH:mm')
      $h = [int]((Get-Date) - $d).TotalHours
      $c.StatDataSub.Text = 'ultima actualizare - ' + (Format-Vechime $d)
      $c.StatDataSub.Foreground = if ($h -ge 30) { Brush '#fbbf24' } else { Brush '#8ba29e' }
    }
  } catch {}
  Load-Rezumat
}
function Load-Rezumat {
  try {
    $r = Read-Json (Join-Path $LocalDir 'ultima-actualizare.json')
    $c.RezumatMagazine.Children.Clear()
    if (-not $r) { return }
    $c.RezumatTxt.Inlines.Clear()
    $r1 = New-Object System.Windows.Documents.Run ("+{0:N0} noi" -f [int]$r.noi); $r1.Foreground = Brush '#5eead4'
    $r2 = New-Object System.Windows.Documents.Run ($PUNCT); $r2.Foreground = Brush '#5f7a75'
    $r3 = New-Object System.Windows.Documents.Run ("{0}{1:N0} expirate" -f $MINUS, [int]$r.disparute); $r3.Foreground = Brush '#fb923c'
    $c.RezumatTxt.Inlines.Add($r1); $c.RezumatTxt.Inlines.Add($r2); $c.RezumatTxt.Inlines.Add($r3)
    $d = Get-Data $r.la
    $doar = if ($r.magazin) { " (doar $($script:NumeMagazine["$($r.magazin)"]))" } else { '' }
    $c.RezumatSub.Text = ("Total {0:N0} oferte in catalog{1}{2}{3}" -f [int]$r.total, $PUNCT, $(if ($d) { $d.ToString('dd.MM.yyyy HH:mm') + ' (' + (Format-Vechime $d) + ')' } else { '' }), $doar)
    $lista = @($r.peMagazin.PSObject.Properties | Sort-Object { [int]$_.Value } -Descending)
    foreach ($q in $lista) {
      $b = New-Object System.Windows.Controls.Border; $b.Style = $win.FindResource('Tile'); $b.Padding = Th 12 6 12 6; $b.Margin = Th 0 0 8 8
      $sp = New-Object System.Windows.Controls.StackPanel; $sp.Orientation = 'Horizontal'
      $nm = $script:NumeMagazine["$($q.Name)"]; if (-not $nm) { $nm = $q.Name }
      [void]$sp.Children.Add((New-Text $nm '#dbe6e4' 12 $true))
      $n2 = New-Text ('  {0:N0}' -f [int]$q.Value) '#5eead4' 12 $true; [void]$sp.Children.Add($n2)
      $b.Child = $sp
      [void]$c.RezumatMagazine.Children.Add($b)
    }
  } catch {}
}
function Find-BackupDir {
  foreach ($d in (Get-PSDrive -PSProvider FileSystem -ErrorAction SilentlyContinue)) {
    if (-not $d.Root -or $d.Root -match '^[AB]:') { continue }
    foreach ($sub in 'My Drive', 'Contul meu Drive', 'Drive-ul meu') {
      $p = Join-Path $d.Root (Join-Path $sub 'Site Pretino.ro BACKUP')
      if (Test-Path $p) { return $p }
    }
  }
  return $null
}
function Load-Backup {
  try {
    $script:BackupDir = Find-BackupDir
    if (-not $script:BackupDir) { $c.BackupTxt.Text = "Nu gasesc folderul 'Site Pretino.ro BACKUP' pe Google Drive. Porneste Google Drive pentru desktop."; $c.BackupTxt.Foreground = Brush '#fbbf24'; return }
    $z = Get-ChildItem $script:BackupDir -Filter 'Pretino-BACKUP-*.zip' -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if (-not $z) { $c.BackupTxt.Text = 'Niciun backup inca in folderul de pe Google Drive.'; $c.BackupTxt.Foreground = Brush '#fbbf24'; return }
    $zile = ((Get-Date) - $z.LastWriteTime).TotalDays
    $c.BackupTxt.Text = "Ultimul backup: $(Format-Vechime $z.LastWriteTime) ($($z.LastWriteTime.ToString('dd.MM.yyyy HH:mm')), $([math]::Round($z.Length / 1MB, 1)) MB)."
    $c.BackupTxt.Foreground = if ($zile -gt 3) { Brush '#fbbf24' } else { Brush '#8ba29e' }
  } catch { $c.BackupTxt.Text = "Nu am putut verifica backupul: $_" }
}
$c.BBackupFolder.Add_Click({ if (-not $script:BackupDir) { Load-Backup }; if ($script:BackupDir) { Start-Process explorer.exe $script:BackupDir } else { $c.Stare.Text = 'Nu gasesc folderul de backup pe Google Drive.' } })

# ---------- Butoanele de pe Acasa ----------
$CmdBackup = 'powershell -NoProfile -ExecutionPolicy Bypass -File scripts\backup-drive.ps1'
$c.BPreview.Add_Click({
  if ($script:Preview -and -not $script:Preview.HasExited) { Start-Process 'http://localhost:3100'; return }
  $flag = if ($c.Demo.IsChecked) { ' --demo' } else { '' }
  Start-Pasi 'previzualizare' @(@{ n = 'Construiesc site-ul' + $(if ($flag) { ' (DEMO)' } else { '' }); cmd = "bun scripts/build.js$flag" }) {
    $script:Preview = Start-Process -FilePath 'cmd.exe' -ArgumentList "/c cd /d `"$Root`" && bun scripts/serve.js" -WindowStyle Hidden -PassThru
    $c.Stare.Text = 'Previzualizare pornita: http://localhost:3100 (se deschide in browser).'
    $tt = New-Object System.Windows.Threading.DispatcherTimer
    $tt.Interval = [TimeSpan]::FromMilliseconds(1500)
    $tt.Add_Tick({ param($s, $e) $s.Stop(); Start-Process 'http://localhost:3100' })
    $tt.Start()
  }
})
$c.BOprestePreview.Add_Click({
  if ($script:Preview -and -not $script:Preview.HasExited) { & taskkill /PID $script:Preview.Id /T /F | Out-Null }
  $script:Preview = $null; $c.Stare.Text = 'Previzualizare oprita.'
})
$c.BProgram.Add_Click({
  Start-Pasi 'actualizare-program' @(@{ n = 'Aduc ultima versiune a programului'; cmd = 'powershell -NoProfile -ExecutionPolicy Bypass -File scripts\actualizeaza-program.ps1' }) {
    $vNou = (Get-Content (Join-Path $Root 'versiune-program.txt') -ErrorAction SilentlyContinue | Select-Object -First 1)
    if ($vNou -and $vNou -ne $AppVersion) {
      $r = [System.Windows.MessageBox]::Show("Versiune noua: v$vNou (acum v$AppVersion). Repornesc programul acum?", 'Actualizare program', 'YesNo', 'Question')
      if ($r -eq 'Yes') {
        $vbs = Join-Path $PSScriptRoot 'Porneste-ascuns.vbs'
        if (Test-Path $vbs) { Start-Process -FilePath 'wscript.exe' -ArgumentList "//nologo `"$vbs`"" } else { Start-Process -FilePath (Join-Path $Root 'Pretino.bat') }
        $win.Close()
      } else { $c.Stare.Text = "Versiune noua v$vNou descarcata. Reporneste programul ca s-o folosesti." }
    } else { $c.Stare.Text = "Programul e la zi (v$AppVersion)." }
  }
})
$c.BActualizare.Add_Click({ Start-Pasi 'actualizare' @(@{ n = 'Actualizez ofertele'; cmd = 'bun scripts/actualizare.js' }) })
$c.BTeste.Add_Click({ Start-Pasi 'teste' @(@{ n = 'Rulez testele'; cmd = 'bun scripts/test.js' }) })
$c.BPartajare.Add_Click({ Start-Pasi 'imagini-partajare' @(@{ n = 'Construiesc site-ul'; cmd = 'bun scripts/build.js' }, @{ n = 'Creez imaginile'; cmd = 'bun scripts/imagini-partajare.js --n 10' }) { $c.Stare.Text = 'Imaginile sunt gata in rapoarte\partajare.'; $d = Join-Path $Root 'rapoarte\partajare'; if (Test-Path $d) { Start-Process explorer.exe $d } } })
$c.BBackup.Add_Click({ Start-Pasi 'backup' @(@{ n = 'Backup pe Google Drive'; cmd = $CmdBackup }) { Load-Backup; $c.Stare.Text = "Backup terminat. $($c.BackupTxt.Text)" } })
$c.BLive.Add_Click({
  $r = [System.Windows.MessageBox]::Show("Rulez testele, actualizez preturile din magazine si public LIVE pe pretino.ro versiunea de pe main?`n`nDupa publicare trimit paginile noi la Bing si fac backup pe Google Drive.", 'PUBLICA LIVE', 'YesNo', 'Warning')
  if ($r -ne 'Yes') { return }
  Start-Pasi 'publica-live' @(
    @{ n = 'Teste'; cmd = 'bun scripts/test.js'; intreaba = "Testele au gasit probleme (vezi jurnalul de jos, randurile rosii).`n`nPublic totusi pe pretino.ro?" },
    @{ n = 'Actualizez preturile'; cmd = 'bun scripts/actualizare.js' },
    @{ n = 'Public pe pretino.ro'; cmd = 'bun scripts/publica.js --live' },
    @{ n = 'Trimit paginile noi la Bing'; cmd = 'bun scripts/seo-motoare.js --trimite'; optional = $true },
    @{ n = 'Backup pe Google Drive'; cmd = $CmdBackup; optional = $true }
  ) {
    Load-Backup
    $r = Read-Json (Join-Path $LocalDir 'ultima-actualizare.json')
    $rez = if ($r) { (" Catalog: {0:N0} oferte (+{1:N0} noi, {2}{3:N0} expirate)." -f [int]$r.total, [int]$r.noi, $MINUS, [int]$r.disparute) } else { '' }
    $av = if ($script:Avertismente) { " Atentie: $($script:Avertismente) pasi cu avertisment (galben)." } else { '' }
    $c.Stare.Text = "Publicat pe pretino.ro.$rez$av"
  }
})

# ---------- Pagina Magazine: card pentru fiecare magazin cu starea ultimei citiri ----------
function Load-PanouMagazine {
  $c.PanouMagazine.Children.Clear()
  $stari = Read-Json (Join-Path $LocalDir 'stare-magazine.json')
  foreach ($m in (Read-Json (Join-Path $Root 'data\magazine.json'))) {
    if (-not $m.sursa) { continue }
    $s = Get-Prop $stari "$($m.id)"
    $card = New-Object System.Windows.Controls.Border
    $card.Style = $win.FindResource('Card'); $card.Width = 300; $card.Margin = Th 0 0 14 14
    if ($s -and -not $s.ok -and $m.activ) { $card.BorderBrush = Brush '#5a2330' }
    $sp = New-Object System.Windows.Controls.StackPanel

    $hdr = New-Object System.Windows.Controls.DockPanel; $hdr.Margin = Th 0 0 0 4
    $pill = if ($m.activ) { New-Pastila 'ACTIV' '#12302b' '#5eead4' } else { New-Pastila 'OPRIT' '#2a1d14' '#fb923c' }
    [System.Windows.Controls.DockPanel]::SetDock($pill, 'Right'); [void]$hdr.Children.Add($pill)
    [void]$hdr.Children.Add((New-Text "$($m.nume)" '#f3f8f7' 17 $true))
    [void]$sp.Children.Add($hdr)

    $nr = [int]$script:NrPeMagazin["$($m.id)"]
    $info = New-Text $(if ($nr -gt 0) { ('{0:N0} oferte in catalog' -f $nr) } else { 'nicio oferta in catalog' }) '#8ba29e'
    $info.Margin = Th 0 0 0 6; [void]$sp.Children.Add($info)

    # starea ultimei citiri
    $rand = New-Object System.Windows.Controls.DockPanel; $rand.Margin = Th 0 0 0 4
    $dot = New-Object System.Windows.Shapes.Ellipse; $dot.Width = 8; $dot.Height = 8; $dot.Margin = Th 0 5 8 0; $dot.VerticalAlignment = 'Top'
    if (-not $s) { $dot.Fill = Brush '#5f7a75'; $txt = New-Text 'Nicio citire inregistrata inca (apare dupa urmatoarea actualizare).' '#5f7a75' 12 }
    elseif ($s.ok) { $dot.Fill = Brush '#22c55e'; $txt = New-Text ("Citit cu succes " + (Format-Vechime (Get-Data $s.la))) '#a7c4bf' 12 }
    else {
      $dot.Fill = Brush '#f43f5e'
      $ult = if ($s.ultimaReusita) { ' Ultima citire reusita: ' + (Format-Vechime (Get-Data $s.ultimaReusita)) + '.' } else { '' }
      $txt = New-Text ("Eroare " + (Format-Vechime (Get-Data $s.la)) + ": $($s.eroare).$ult Ofertele vechi au ramas.") '#fb7185' 12
    }
    [void]$rand.Children.Add($dot); [void]$rand.Children.Add($txt); [void]$sp.Children.Add($rand)
    if ($s -and $s.ok) {
      $dl = New-Object System.Windows.Controls.TextBlock; $dl.FontSize = 12; $dl.Margin = Th 16 0 0 0
      $a1 = New-Object System.Windows.Documents.Run ("+{0:N0} noi" -f [int]$s.adaugate); $a1.Foreground = Brush '#5eead4'
      $a2 = New-Object System.Windows.Documents.Run $PUNCT; $a2.Foreground = Brush '#5f7a75'
      $a3 = New-Object System.Windows.Documents.Run ("{0}{1:N0} disparute" -f $MINUS, [int]$s.disparute); $a3.Foreground = Brush '#fb923c'
      $dl.Inlines.Add($a1); $dl.Inlines.Add($a2); $dl.Inlines.Add($a3)
      if ($s.citite) { $a4 = New-Object System.Windows.Documents.Run ("$PUNCT{0:N0} citite" -f [int]$s.citite); $a4.Foreground = Brush '#5f7a75'; $dl.Inlines.Add($a4) }
      [void]$sp.Children.Add($dl)
    }

    $g = New-Object System.Windows.Controls.Grid; $g.Margin = Th 0 12 0 0
    $c1 = New-Object System.Windows.Controls.ColumnDefinition; $c1.Width = [System.Windows.GridLength]::new(1, 'Star')
    $c2 = New-Object System.Windows.Controls.ColumnDefinition; $c2.Width = [System.Windows.GridLength]::Auto
    $g.ColumnDefinitions.Add($c1); $g.ColumnDefinitions.Add($c2)
    $b = New-Object System.Windows.Controls.Button
    $b.Content = 'Actualizeaza'
    $b.Style = if ($m.activ) { $win.FindResource('BtnVerde') } else { $win.FindResource('BtnGri') }
    $b.Tag = @("$($m.id)", "$($m.nume)"); $b.IsEnabled = [bool]$m.activ; $b.ToolTip = "Actualizeaza doar ofertele $($m.nume)"
    $b.Margin = Th 0 0 8 0
    $b.Add_Click({ param($s2, $e) $v = $s2.Tag; Start-Pasi "actualizare-$($v[0])" @(@{ n = "Actualizez $($v[1])"; cmd = "bun scripts/actualizare.js --magazin $($v[0])" }) })
    $t = New-Object System.Windows.Controls.Button
    $t.Content = if ($m.activ) { 'Opreste' } else { 'Porneste' }
    $t.Style = if ($m.activ) { $win.FindResource('BtnGri') } else { $win.FindResource('BtnAlbastru') }
    $t.Tag = @("$($m.id)", $(if ($m.activ) { 'off' } else { 'on' }), "$($m.nume)"); $t.Margin = Th 0 0 0 0
    $t.ToolTip = if ($m.activ) { "Scoate temporar $($m.nume) de pe site (la urmatoarea publicare)" } else { "Readuce $($m.nume) pe site (la urmatoarea publicare)" }
    $t.Add_Click({ param($s2, $e)
      $v = $s2.Tag
      $msg = if ($v[1] -eq 'off') { "Opresti temporar $($v[2])? Ofertele lui dispar de pe site dupa urmatoarea PUBLICA LIVE si nu mai sunt citite la actualizare. Il poti porni oricand." } else { "Pornesti din nou $($v[2])? Ofertele lui revin pe site dupa urmatoarea PUBLICA LIVE." }
      $r = [System.Windows.MessageBox]::Show($msg, 'Magazin', 'YesNo', 'Question')
      if ($r -ne 'Yes') { return }
      Start-Pasi "magazin-$($v[0])" @(@{ n = $(if ($v[1] -eq 'off') { "Opresc $($v[2])" } else { "Pornesc $($v[2])" }); cmd = "bun scripts/magazin.js $($v[0]) $($v[1])" }) { $c.Stare.Text = (Get-PrimaLinie) + '  Apasa PUBLICA LIVE ca sa se vada pe site.' }
    })
    [System.Windows.Controls.Grid]::SetColumn($t, 1)
    [void]$g.Children.Add($b); [void]$g.Children.Add($t)
    [void]$sp.Children.Add($g)

    # linkuri: magazinul si reteaua de afiliere
    $lk = New-Object System.Windows.Controls.WrapPanel; $lk.Margin = Th 0 10 0 0
    if ($m.domeniu) {
      $l1 = New-Object System.Windows.Controls.Button; $l1.Style = $win.FindResource('Link'); $l1.Content = "Deschide $($m.domeniu)"; $l1.Tag = "https://www.$($m.domeniu)/"
      $l1.Add_Click({ param($s2, $e) Start-Process $s2.Tag }); [void]$lk.Children.Add($l1)
    }
    $retea = switch ("$($m.sursa)") { '2performant' { @('2Performant', 'https://app.2performant.com/') } 'profitshare' { @('Profitshare', 'https://www.profitshare.ro/') } default { $null } }
    if ($retea) {
      $l2 = New-Object System.Windows.Controls.Button; $l2.Style = $win.FindResource('Link'); $l2.Content = "Deschide $($retea[0])"; $l2.Tag = $retea[1]
      $l2.Add_Click({ param($s2, $e) Start-Process $s2.Tag }); [void]$lk.Children.Add($l2)
    }
    [void]$sp.Children.Add($lk)
    $card.Child = $sp
    $card.IsEnabled = -not (Test-Ocupat)
    [void]$c.PanouMagazine.Children.Add($card)
  }
}
# Primul rand util din jurnalul sarcinii curente (pentru mesajele scurte de stare)
function Get-PrimaLinie {
  $t = "$(Read-Log $script:LogFile)"
  $l = @($t -split "`r?`n" | Where-Object { $_.Trim() -and $_ -notmatch '^=====' } | Select-Object -First 1)
  if ($l.Count) { return $l[0].Trim() } else { return 'Gata.' }
}

# ---------- SEO si motoare de cautare (ruleaza pe site-ul live; scripts/seo-motoare.js) ----------
function Get-CuloareScor($v) { if ($v -ge 90) { return '#22c55e' } elseif ($v -ge 50) { return '#fbbf24' } else { return '#f43f5e' } }
function Load-Seo {
  try {
    $ist = @(Read-Json (Join-Path $LocalDir 'seo-istoric.json'))
    $ist = @($ist | Where-Object { $_ })
    if (-not $ist.Count) { return }
    # ultima trimitere la Bing
    $tr = @($ist | Where-Object { $_.trimise -and -not $_.trimise.eroare } | Select-Object -Last 1)
    if ($tr.Count) { $c.SeoBing.Text = "Ultima trimitere la Bing: $(Format-Vechime (Get-Data $tr[0].la)) ($([int]$tr[0].trimise.nr) pagini)." }
    # viteza: ultima masuratoare + diferenta fata de cea dinainte
    $vz = @($ist | Where-Object { $_.viteza -and @($_.viteza).Count })
    if ($vz.Count) {
      $ult = $vz[$vz.Count - 1]; $ant = if ($vz.Count -ge 2) { $vz[$vz.Count - 2] } else { $null }
      $c.SeoVitezaData.Text = (Get-Data $ult.la).ToString('dd.MM.yyyy HH:mm')
      $c.SeoViteza.Children.Clear()
      foreach ($p in @($ult.viteza)) {
        $b = New-Object System.Windows.Controls.Border; $b.Style = $win.FindResource('Tile'); $b.Margin = Th 0 0 10 10; $b.MinWidth = 210
        $sp = New-Object System.Windows.Controls.StackPanel
        $nume = switch -Regex ("$($p.pagina)") { '^/$' { 'Prima pagina' } '/categorie/' { 'O categorie' } '/magazin/' { 'Un magazin' } default { "$($p.pagina)" } }
        [void]$sp.Children.Add((New-Text $nume '#8ba29e' 12))
        $rd = New-Object System.Windows.Controls.StackPanel; $rd.Orientation = 'Horizontal'
        $nr = New-Text "$([int]$p.perf)" (Get-CuloareScor ([int]$p.perf)) 30 $true; [void]$rd.Children.Add($nr)
        if ($ant) {
          $pa = @($ant.viteza | Where-Object { $_.pagina -eq $p.pagina } | Select-Object -First 1)
          if ($pa.Count) {
            $dif = [int]$p.perf - [int]$pa[0].perf
            if ($dif -ne 0) { $sg = if ($dif -gt 0) { [string][char]0x25B2 + " +$dif" } else { [string][char]0x25BC + " $dif" }; $dt = New-Text "  $sg" $(if ($dif -gt 0) { '#22c55e' } else { '#f43f5e' }) 13 $true; $dt.VerticalAlignment = 'Center'; [void]$rd.Children.Add($dt) }
          }
        }
        [void]$sp.Children.Add($rd)
        [void]$sp.Children.Add((New-Text 'performanta' '#5f7a75' 11))
        [void]$sp.Children.Add((New-Text ("Accesibilitate {0}{1}Practici {2}{1}SEO {3}" -f [int]$p.acc, $PUNCT, [int]$p.practici, [int]$p.seo) '#a7c4bf' 12))
        [void]$sp.Children.Add((New-Text ("LCP {0}{1}CLS {2}" -f $p.lcp, $PUNCT, $p.cls) '#5f7a75' 12))
        $b.Child = $sp
        [void]$c.SeoViteza.Children.Add($b)
      }
    }
    # istoric (cele mai noi primele)
    $c.SeoIstoric.Children.Clear()
    $k = 0
    for ($i = $ist.Count - 1; $i -ge 0 -and $k -lt 10; $i--) {
      $x = $ist[$i]; $k++
      $parti = @()
      if ($x.verifica) { $parti += $(if ([int]$x.verifica.probleme) { "Verificare: $([int]$x.verifica.probleme) probleme ($([int]$x.verifica.pagini) pagini)" } else { "Verificare: totul in regula ($([int]$x.verifica.pagini) pagini)" }) }
      if ($x.trimise) { $parti += $(if ($x.trimise.eroare) { 'Bing: trimiterea a dat eroare' } else { "Bing: $([int]$x.trimise.nr) pagini trimise" }) }
      if ($x.viteza) { $parti += ('Viteza: ' + ((@($x.viteza) | ForEach-Object { [int]$_.perf }) -join ' / ')) }
      $rau = ($x.verifica -and [int]$x.verifica.probleme) -or ($x.trimise -and $x.trimise.eroare)
      $rd = New-Object System.Windows.Controls.DockPanel; $rd.Margin = Th 0 0 0 6
      $dt = New-Text ((Get-Data $x.la).ToString('dd.MM.yyyy HH:mm')) '#5f7a75' 12; $dt.Width = 120; [void]$rd.Children.Add($dt)
      [void]$rd.Children.Add((New-Text ($parti -join $PUNCT) $(if ($rau) { '#fb7185' } else { '#dbe6e4' }) 12))
      [void]$c.SeoIstoric.Children.Add($rd)
    }
  } catch {}
}
$c.STot.Add_Click({ Start-Pasi 'seo-tot' @(@{ n = 'Verific site-ul, trimit la Bing si masor viteza'; cmd = 'bun scripts/seo-motoare.js --tot' }) })
$c.SVerifica.Add_Click({ Start-Pasi 'seo-verifica' @(@{ n = 'Verific site-ul live'; cmd = 'bun scripts/seo-motoare.js --verifica' }) })
$c.STrimite.Add_Click({ Start-Pasi 'seo-trimite' @(@{ n = 'Trimit paginile noi la Bing'; cmd = 'bun scripts/seo-motoare.js --trimite' }) })
$c.SViteza.Add_Click({ Start-Pasi 'seo-viteza' @(@{ n = 'Masor viteza pe mobil'; cmd = 'bun scripts/seo-motoare.js --viteza' }) })
$c.SNoi.Add_Click({ Start-Pasi 'seo-pagini-noi' @(@{ n = 'Caut paginile noi netrimise'; cmd = 'bun scripts/seo-motoare.js --noi' }) { $c.Stare.Text = (Get-PrimaLinie).Trim('= ') + '. Lista e in jurnalul de jos.' } })
$c.SGSitemap.Add_Click({ Start-Process 'https://search.google.com/search-console/sitemaps?resource_id=sc-domain%3Apretino.ro' })
$c.SGInspect.Add_Click({ Start-Process 'https://search.google.com/search-console/inspect?resource_id=sc-domain%3Apretino.ro' })
$c.SGPerf.Add_Click({ Start-Process 'https://search.google.com/search-console/performance/search-analytics?resource_id=sc-domain%3Apretino.ro' })
$c.SRich.Add_Click({ Start-Process 'https://search.google.com/test/rich-results?url=https%3A%2F%2Fpretino.ro%2F' })
$c.SBing.Add_Click({ Start-Process 'https://www.bing.com/webmasters' })
$c.SPageSpeed.Add_Click({ Start-Process 'https://pagespeed.web.dev/analysis?url=https%3A%2F%2Fpretino.ro%2F&form_factor=mobile' })

# ---------- Campanii si oferte PC Garage (modul propriu Pretino; ruleaza in fundal) ----------
$StopFlag = Join-Path $LocalDir 'opreste-campanii.flag'
function New-RandLista($pastila, $fundal, $culoare, $titlu, $sub) {
  $d = New-Object System.Windows.Controls.DockPanel; $d.Margin = Th 2 3 2 3
  $p = New-Pastila $pastila $fundal $culoare; $p.Margin = Th 0 1 10 0; $p.VerticalAlignment = 'Top'
  [System.Windows.Controls.DockPanel]::SetDock($p, 'Left'); [void]$d.Children.Add($p)
  $sp = New-Object System.Windows.Controls.StackPanel
  $t1 = New-Text $titlu '#e6eeec' 13 $true; $t1.TextWrapping = 'NoWrap'; $t1.TextTrimming = 'CharacterEllipsis'; [void]$sp.Children.Add($t1)
  if ($sub) { $t2 = New-Text $sub '#5f7a75' 11; $t2.TextWrapping = 'NoWrap'; $t2.TextTrimming = 'CharacterEllipsis'; [void]$sp.Children.Add($t2) }
  [void]$d.Children.Add($sp)
  return $d
}
function Load-Surse {
  $c.CSurse.Items.Clear()
  $cfg = Read-Json (Join-Path $Root 'data\campanii-surse.json')
  if (-not $cfg) { $cfg = Read-Json (Join-Path $Root 'data\campanii-surse.default.json') }
  if (-not $cfg) { return }
  foreach ($s in $cfg.surse) {
    $it = New-Object System.Windows.Controls.ListBoxItem
    $titlu = if ($s.titlu) { "$($s.titlu)" } else { "$($s.url)" }
    $sub = "$($s.url)" + $(if ($s.descoperita) { $PUNCT + 'descoperita automat' } else { '' })
    $it.Content = if ($s.activ -eq $false) { New-RandLista 'OPRIT' '#2a1d14' '#fb923c' $titlu $sub } else { New-RandLista 'ACTIV' '#12302b' '#5eead4' $titlu $sub }
    $it.ToolTip = "$($s.url)"
    $it.Tag = $s
    [void]$c.CSurse.Items.Add($it)
  }
}
function Load-Campanii {
  $c.CCampanii.Items.Clear()
  $d = Read-Json (Join-Path $Root 'data\campanii.json')
  if (-not $d) { return }
  foreach ($p in $d.PSObject.Properties) {
    $x = $p.Value
    $it = New-Object System.Windows.Controls.ListBoxItem
    $st = "$($x.stare)".ToUpper(); if (-not $st) { $st = '?' }
    $culori = if ($x.neverificata) { @('#2b2310', '#fbbf24') } elseif ($st -match 'ACTIV') { @('#12302b', '#5eead4') } elseif ($st -match 'EXPIR|INCHEI|TERMIN') { @('#1c2422', '#8ba29e') } else { @('#2b2310', '#fbbf24') }
    if ($x.neverificata) { $st = 'NEVERIFICATA' }
    $vf = if ($x.ultimaVerificareReusita) { 'verificata ' + (Format-Vechime (Get-Data $x.ultimaVerificareReusita)) } else { 'neverificata inca' }
    $sub = (@($(if ($x.reducereAnuntata) { "$($x.reducereAnuntata)" }), "$(@($x.produse).Count) produse", $vf) | Where-Object { $_ }) -join $PUNCT
    $it.Content = New-RandLista $st $culori[0] $culori[1] "$($x.titlu)" $sub
    $it.ToolTip = "$($x.url)"
    $it.Tag = $x
    [void]$c.CCampanii.Items.Add($it)
  }
}
$script:UltimaAsteptare = 0
$script:InNotificare = $false
function Show-Progres {
  $p = Read-Json (Join-Path $Root 'logs\campanii-progres.json')
  if (-not $p) { return }
  $ruleaza = [bool]($script:ProcC -and -not $script:ProcC.HasExited)
  if ($p.stare -eq 'asteapta_utilizator' -and $p.asteapta -and $p.asteapta.id -ne $script:UltimaAsteptare -and -not $script:InNotificare -and $ruleaza) {
    $script:UltimaAsteptare = $p.asteapta.id
    $script:InNotificare = $true
    [System.Media.SystemSounds]::Exclamation.Play()
    $c.Stare.Text = 'Campanii: ASTEPT VERIFICAREA ANTI-BOT - completeaz-o in fereastra de browser deschisa.'
    Show-Notificare 'Pretino - verificare anti-bot' 'PC Garage cere verificare. Completeaz-o in fereastra de browser deschisa.'
    [void][System.Windows.MessageBox]::Show($win, "Magazinul cere verificare anti-bot ($($p.asteapta.url)).`n`nS-a deschis o fereastra de browser: bifeaza verificarea (si apasa Trimite daca exista).`nDupa aceea programul continua singur. Apasa OK ca sa inchizi acest mesaj.", 'Verificare anti-bot necesara', 'OK', 'Information')
    $script:InNotificare = $false
  }
  $k = $p.contoare
  $c.CTPagini.Text = ('{0:N0}' -f [int]$k.paginiCitite)
  $c.CTProduse.Text = ('{0:N0}' -f [int]$k.produseCitite)
  $c.CTCampanii.Text = "$([int]$k.campaniiNoi) / $([int]$k.campaniiActualizate)"
  $c.CTErori.Text = "$([int]$k.erori)"
  $c.CTErori.Foreground = if ([int]$k.erori -gt 0) { Brush '#fb7185' } else { Brush '#f3f8f7' }
  $tot = 0; $gata = 0; $curent = $null
  foreach ($q in $p.magazine.PSObject.Properties) { $tot += [int]$q.Value.surse; $gata += [int]$q.Value.surseGata; if ($q.Value.sursaCurenta) { $curent = $q.Value.sursaCurenta } }
  $stareTxt = switch ("$($p.stare)") { 'ruleaza' { 'ruleaza' } 'asteapta_utilizator' { 'astept verificarea anti-bot' } 'terminat' { 'terminat' } 'oprit' { 'oprit (se poate relua)' } default { "$($p.stare)" } }
  if (-not $ruleaza -and $stareTxt -eq 'ruleaza') { $stareTxt = 'intrerupt (apasa Reia verificarea intrerupta)' }
  if ($tot -gt 0) {
    $proc = [math]::Min(100, [math]::Round(100 * $gata / $tot))
    $c.CBara.Value = $proc
    $c.CProcent.Text = "$proc%  ($gata din $tot surse)"
  } else { $c.CBara.Value = 0; $c.CProcent.Text = $(if ($ruleaza) { 'pornesc...' } else { '' }) }
  $c.CProgres.Text = "Stare: $stareTxt" + $(if ($ruleaza -and $curent) { "$PUNCT acum: $curent" } else { '' }) + $(if ($p.actualizat) { "$PUNCT ultima modificare " + (Format-Vechime (Get-Data $p.actualizat)) } else { '' })
}
function Start-Camp($args2) {
  if (Test-Ocupat) { $c.Stare.Text = 'Asteapta sa se termine ce ruleaza acum (sau apasa Opreste).'; return }
  Remove-Item $StopFlag -ErrorAction SilentlyContinue
  $script:LogFile = Join-Path $LogDir ("campanii-{0}.txt" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
  $script:JurnalLung = -1
  $c.Stare.Text = 'Campanii: ruleaza in fundal...'
  $script:ProcC = Start-Process -FilePath 'cmd.exe' -ArgumentList "/c cd /d `"$Root`" && bun scripts/campanii.js $args2 --magazin toate > `"$script:LogFile`" 2>&1" -WindowStyle Hidden -PassThru
  $null = $script:ProcC.Handle
  Update-Butoane
}
function Stop-Campanii {
  New-Item -ItemType Directory -Force -Path (Split-Path $StopFlag) | Out-Null
  Set-Content -Path $StopFlag -Value 'stop'
  $c.Stare.Text = 'Opresc campaniile dupa pagina curenta; progresul se salveaza...'
}
function Mag-DinUrl($u) { if ($u -match '^https?://(www\.)?pcgarage\.ro/') { return 'pcgarage' } else { return $null } }
# Comenzile scurte ale modulului de campanii (adauga / sterge / comuta sursa) ruleaza si ele in fundal
function Start-CampScurt($nume, $text, $argList, $laFinal) {
  $q = ($argList | ForEach-Object { '"' + ("$_" -replace '"', "'") + '"' }) -join ' '
  Start-Pasi $nume @(@{ n = $text; cmd = "bun scripts/campanii.js $q" }) $laFinal
}
$c.CCauta.Add_Click({ Start-Camp '--campanii' })
$c.CActualizeaza.Add_Click({ Start-Camp '--complet' })
$c.CReia.Add_Click({ Start-Camp '--complet --reia' })
$c.COpreste.Add_Click({ Stop-Campanii })
$c.CVerifica.Add_Click({ Start-Pasi 'browser-verificare' @(@{ n = 'Deschid browserul pentru verificare'; cmd = 'bun scripts/deschide-browser.js' }) { $c.Stare.Text = (Get-PrimaLinie) + '  (dupa ce site-ul PC Garage se deschide normal, LASA fereastra Chrome deschisa si porneste campaniile)' } })
$c.CRaport.Add_Click({
  $f = Join-Path $Root 'rapoarte\ultimul-raport-campanii.txt'
  if (Test-Path $f) { $script:LogFile = $f; $script:JurnalLung = -1; Update-Jurnal } else { Show-JurnalText 'Niciun raport de campanii inca.' }
})
$c.CAdauga.Add_Click({
  $u = $c.CUrl.Text.Trim(); $m = Mag-DinUrl $u
  if (-not $m) { $c.Stare.Text = 'Adresa invalida: trebuie sa inceapa cu https://www.pcgarage.ro/'; return }
  Start-CampScurt 'campanii-sursa' 'Adaug sursa' @('--sursa-adauga', $m, $u, $c.CTitlu.Text.Trim()) { Load-Surse; $c.Stare.Text = Get-PrimaLinie }
})
$c.CManual.Add_Click({
  $u = $c.CUrl.Text.Trim(); $m = Mag-DinUrl $u
  if (-not $m) { $c.Stare.Text = 'Adresa invalida: trebuie sa inceapa cu https://www.pcgarage.ro/'; return }
  Start-CampScurt 'campanii-manual' 'Adaug campania' @('--campanie-manuala', $m, $u, $c.CTitlu.Text.Trim()) { Load-Campanii; $c.Stare.Text = Get-PrimaLinie }
})
$c.CComuta.Add_Click({
  $it = $c.CSurse.SelectedItem; if (-not $it) { $c.Stare.Text = 'Alege o sursa din lista.'; return }
  $act = if ($it.Tag.activ -eq $false) { '--sursa-activeaza' } else { '--sursa-dezactiveaza' }
  Start-CampScurt 'campanii-sursa' 'Schimb starea sursei' @($act, $it.Tag.id) { Load-Surse; $c.Stare.Text = Get-PrimaLinie }
})
$c.CSterge.Add_Click({
  $it = $c.CSurse.SelectedItem; if (-not $it) { $c.Stare.Text = 'Alege o sursa din lista.'; return }
  $r = [System.Windows.MessageBox]::Show("Stergi sursa $($it.Tag.url)?", 'Sterge sursa', 'YesNo', 'Question')
  if ($r -eq 'Yes') { Start-CampScurt 'campanii-sursa' 'Sterg sursa' @('--sursa-sterge', $it.Tag.id) { Load-Surse; $c.Stare.Text = Get-PrimaLinie } }
})
$c.CSurse.Add_SelectionChanged({ $it = $c.CSurse.SelectedItem; if ($it) { $c.CUrl.Text = $it.Tag.url; $c.CTitlu.Text = "$($it.Tag.titlu)" } })
$c.CCampanii.Add_SelectionChanged({
  $it = $c.CCampanii.SelectedItem; if (-not $it) { return }
  $x = $it.Tag
  $c.CDetalii.Text = ("Titlu: {0}`nMagazin: {1} | Stare: {2} | Ultima verificare reusita: {3}`nPagina oficiala: {4}`nReducere anuntata: {5} | Cod promotional: {6} | Valabila: {7} - {8}`nDescriere: {9}`nConditii: {10}`nProduse asociate: {11} | Aprobare publicare: {12} | Eligibil afiliere: {13}" -f $x.titlu, $x.magazin, $x.stare, $x.ultimaVerificareReusita, $x.url, $x.reducereAnuntata, $x.codPromotional, $x.inceput, $x.sfarsit, $x.descriere, (($x.conditii) -join ' ; '), (@($x.produse).Count), $x.aprobarePublicare, $x.eligibilAfiliere)
})
$c.CDeschide.Add_Click({
  $it = $c.CCampanii.SelectedItem; $u = $null
  if ($it) { $u = $it.Tag.url } elseif ($c.CSurse.SelectedItem) { $u = $c.CSurse.SelectedItem.Tag.url }
  if ($u -and (Mag-DinUrl $u)) { Start-Process $u }
})

# ---------- Ceasul programului: urmareste sarcinile, campaniile si actualizarea din fundal ----------
$timer = New-Object System.Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(700)
$timer.Add_Tick({
  if ($script:InTick) { return }
  $script:InTick = $true
  try {
    Update-Jurnal
    # sfarsitul pasului curent: urmatorul pas, intrebare sau oprire
    if ($script:InSarcina -and $script:Proc -and $script:Proc.HasExited) {
      $p = $script:Pasi[$script:IdxPas]; $cod = $script:Proc.ExitCode
      Update-Jurnal
      if ($script:Oprit) { $p['stare'] = 'oprit'; Stop-Sarcina 'oprit' }
      elseif ($cod -eq 0) { $p['stare'] = 'ok'; Start-PasUrmator }
      elseif ($p['optional']) { $p['stare'] = 'avertisment'; $script:Avertismente++; Start-PasUrmator }
      elseif ($p['intreaba']) {
        $p['stare'] = 'eroare'; Show-Pasi
        $c.Stare.Text = Get-MesajEroare $p['n'] $cod
        Show-Notificare 'Pretino - intrebare' "$($p['n']): a gasit probleme. Raspunde in program." $true
        $r = [System.Windows.MessageBox]::Show($win, "$($c.Stare.Text)`n`n$($p['intreaba'])", 'Pretino', 'YesNo', 'Warning')
        if ($r -eq 'Yes') { $p['stare'] = 'avertisment'; $script:Avertismente++; Start-PasUrmator } else { Stop-Sarcina 'eroare' }
      }
      else { $p['stare'] = 'eroare'; Stop-Sarcina 'eroare' }
    }
    # campaniile PC Garage
    if ($script:ProcC -and $script:ProcC.HasExited) {
      $cod = $script:ProcC.ExitCode
      $script:ProcC = $null
      Load-Surse; Load-Campanii; Load-Stats; Load-PanouMagazine
      if (Test-Path $StopFlag) { $c.Stare.Text = 'Campanii: oprite de tine. Progresul e salvat; apasa Reia verificarea intrerupta ca sa continui.'; Remove-Item $StopFlag -ErrorAction SilentlyContinue }
      elseif ($cod -eq 0) { $c.Stare.Text = 'Campanii: verificare terminata. Vezi raportul pentru ce a ramas neverificat.' }
      else { $c.Stare.Text = Get-MesajEroare 'Campanii PC Garage' $cod }
      Show-Notificare 'Pretino - campanii' $c.Stare.Text ($cod -ne 0)
    }
    # git pull pornit la deschidere (in fundal; oprit daca dureaza peste 30 de secunde)
    if ($script:ProcPull) {
      if ($script:ProcPull.HasExited) {
        $script:ProcPull = $null
        $vNou = (Get-Content (Join-Path $Root 'versiune-program.txt') -ErrorAction SilentlyContinue | Select-Object -First 1)
        if ($vNou -and $vNou -ne $AppVersion) { $c.Stare.Text = "Am descarcat versiunea noua v$vNou. Inchide si porneste programul din nou ca s-o folosesti." }
        elseif ($c.Stare.Text -like 'Ruleaza: verific pe GitHub*') { $c.Stare.Text = 'Gata de lucru.' }
        Load-Stats; Load-PanouMagazine
      } elseif (((Get-Date) - $script:PullStart).TotalSeconds -gt 30) { try { & taskkill /PID $script:ProcPull.Id /T /F | Out-Null } catch {}; $script:ProcPull = $null; $c.Stare.Text = 'Nu am putut verifica GitHub (internet lent?). Poti lucra normal; apasa Actualizeaza programul mai tarziu.' }
    }
    Update-Butoane
    Set-CuloareStare
  } catch {
    try { ("{0}  ceas: {1}`n{2}`n" -f (Get-Date), $_, $_.ScriptStackTrace) | Out-File (Join-Path $LogDir 'eroare-program.txt') -Append -Encoding UTF8 } catch {}
  } finally { $script:InTick = $false }
})

$campTimer = New-Object System.Windows.Threading.DispatcherTimer
$campTimer.Interval = [TimeSpan]::FromMilliseconds(1200)
$campTimer.Add_Tick({ try { Show-Progres } catch {} })

# ---------- Pornire ----------
Load-Stats; Load-PanouMagazine; Load-Surse; Load-Campanii; Show-Progres; Load-Seo
Update-Butoane
$timer.Start(); $campTimer.Start()
# Dupa ce fereastra apare: backupul (cauta pe discuri) si aducerea ultimelor modificari din GitHub, in fundal
$win.Add_ContentRendered({
  Load-Backup
  if (Test-Path (Join-Path $Root '.git')) {
    try {
      $script:PullStart = Get-Date
      $c.Stare.Text = 'Ruleaza: verific pe GitHub daca exista modificari noi...'
      $script:ProcPull = Start-Process -FilePath 'git' -ArgumentList 'pull --rebase --autostash -q' -WorkingDirectory $Root -WindowStyle Hidden -PassThru
    } catch { $script:ProcPull = $null }
  }
})

$win.Add_Closed({
  if ($script:ProcC -and -not $script:ProcC.HasExited) { Stop-Campanii }
  if ($script:Preview -and -not $script:Preview.HasExited) { & taskkill /PID $script:Preview.Id /T /F | Out-Null }
  if ($script:Tava) { try { $script:Tava.Visible = $false; $script:Tava.Dispose() } catch {} }
})

[void]$win.ShowDialog()
