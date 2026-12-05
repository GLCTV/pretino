# Programul Pretino (WPF). Versiunea proprie a programului e in ..\versiune-program.txt.
# Fisierul trebuie sa ramana DOAR ASCII (PowerShell 5.1 il citeste ANSI): diacriticele se scriu ca entitati XML (&#x103; etc.).
# Pornire fara fereastra CMD: Pretino.bat -> gui\Porneste-ascuns.vbs -> acest script (PowerShell ascuns).
Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase
$Root = Split-Path -Parent $PSScriptRoot
$AppVersion = (Get-Content (Join-Path $Root 'versiune-program.txt') -ErrorAction SilentlyContinue | Select-Object -First 1)
if (-not $AppVersion) { $AppVersion = '?' }
$env:Path = "$env:USERPROFILE\.bun\bin;$env:ProgramFiles\Git\cmd;$env:Path"
$LogDir = Join-Path $Root 'logs'
New-Item -ItemType Directory -Force -Path $LogDir | Out-Null
$script:Proc = $null
$script:ProcC = $null
$script:Preview = $null
$script:LogFile = $null
$script:DupaProgram = $false
$script:Oprit = $false
$script:NrPeMagazin = @{}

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
            <RadioButton Name="NavMagazine" Style="{StaticResource Nav}" Tag="Magazine|Actualizeaz&#x103; un singur magazin sau opre&#x219;te-l temporar de pe site.">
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

        <!-- Starea curenta (comuna tuturor paginilor) -->
        <Grid Grid.Row="1">
          <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>
          <Border Name="StareBox" Margin="28,14,28,6" Background="#101b1a" BorderBrush="#16a34a" BorderThickness="1" CornerRadius="12" Padding="16,12">
            <DockPanel>
              <Ellipse Name="StareDot" Width="10" Height="10" Fill="#16a34a" VerticalAlignment="Center" Margin="0,0,12,0"/>
              <TextBlock Name="Stare" FontSize="14" FontWeight="SemiBold" TextWrapping="Wrap" Text="Gata de lucru." VerticalAlignment="Center"/>
            </DockPanel>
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
                      <TextBlock Style="{StaticResource Muted}" Text="Vezi site-ul doar la tine, pe localhost:3100. Nu e public." Margin="0,0,0,10"/>
                      <CheckBox Name="Demo" Content="Folose&#x219;te date DEMO" IsChecked="True" Margin="0,0,0,14"/>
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
                      <TextBlock Style="{StaticResource Muted}" Text="Actualizeaz&#x103; pre&#x21B;urile, pune pe site versiunea de pe main (se vede imediat), trimite paginile noi la Bing &#x219;i face backup pe Google Drive." Margin="0,0,0,14"/>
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
                    <StackPanel><TextBlock Text="Teste" Style="{StaticResource H1}"/><TextBlock Style="{StaticResource Muted}" Text="Verific&#x103; dac&#x103; totul e &#xEE;n regul&#x103; &#xEE;nainte de publicare."/></StackPanel>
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
              </UniformGrid>
            </StackPanel>
          </ScrollViewer>

          <!-- Pagina MAGAZINE -->
          <ScrollViewer Name="PgMagazine" Grid.Row="1" VerticalScrollBarVisibility="Auto" Padding="28,10,28,0" Visibility="Collapsed">
            <StackPanel>
              <TextBlock Style="{StaticResource Muted}" Margin="2,0,0,14" Text="Butonul verde actualizeaz&#x103; doar magazinul respectiv. Opre&#x219;te / Porne&#x219;te se vede pe site dup&#x103; urm&#x103;toarea PUBLIC&#x102; LIVE."/>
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
                    <ComboBox Name="CMagazin" Width="110" SelectedIndex="0" Margin="0,0,10,8" VerticalAlignment="Center" Padding="8,8"><ComboBoxItem Content="toate"/><ComboBoxItem Content="pcgarage"/></ComboBox>
                    <Button Name="CActualizeaza" Style="{StaticResource BtnVerde}">
                      <StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Icon}" Text="&#xE72C;" Margin="0,0,8,0"/><TextBlock Text="Actualizeaz&#x103; campanii &#x219;i oferte"/></StackPanel>
                    </Button>
                    <Button Name="CCauta" Content="Doar caut&#x103; campanii" Style="{StaticResource BtnGri}"/>
                    <Button Name="CReia" Content="Reia verificarea &#xEE;ntrerupt&#x103;" Style="{StaticResource BtnGri}"/>
                    <Button Name="COpreste" Content="Opre&#x219;te" Style="{StaticResource BtnPortocaliu}"/>
                  </WrapPanel>
                  <TextBlock Name="CProgres" Style="{StaticResource Muted}" Margin="0,6,0,10" Text="Campanii: nicio verificare &#xEE;n aceast&#x103; sesiune."/>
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
                  <DockPanel><TextBlock DockPanel.Dock="Top" Text="Surse configurate" Style="{StaticResource H1}" Margin="0,0,0,10"/><Border CornerRadius="9" Background="#0b1413" BorderBrush="#243633" BorderThickness="1" Padding="2"><ListBox Name="CSurse" Height="140"/></Border></DockPanel>
                </Border>
                <Border Grid.Column="1" Style="{StaticResource Card}" Margin="8,0,0,16">
                  <DockPanel><TextBlock DockPanel.Dock="Top" Text="Campanii g&#x103;site" Style="{StaticResource H1}" Margin="0,0,0,10"/><Border CornerRadius="9" Background="#0b1413" BorderBrush="#243633" BorderThickness="1" Padding="2"><ListBox Name="CCampanii" Height="140"/></Border></DockPanel>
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
                  <TextBlock Style="{StaticResource Muted}" Margin="0,0,0,14" Text="Nu modific&#x103; site-ul &#x219;i nu public&#x103; nimic. Raportul apare &#xEE;n jurnalul de jos."/>
                  <WrapPanel>
                    <Button Name="STot" Style="{StaticResource BtnVerde}" Padding="18,12">
                      <StackPanel Orientation="Horizontal"><TextBlock Style="{StaticResource Icon}" Text="&#xE768;" Margin="0,0,8,0"/><TextBlock Text="F&#x103; tot (verific&#x103; + Bing + vitez&#x103;)"/></StackPanel>
                    </Button>
                    <Button Name="SVerifica" Content="Verific&#x103; site-ul live" Style="{StaticResource BtnGri}" Padding="16,12"/>
                    <Button Name="STrimite" Content="Trimite paginile noi la Bing" Style="{StaticResource BtnGri}" Padding="16,12"/>
                    <Button Name="SViteza" Content="M&#x103;soar&#x103; viteza (mobil)" Style="{StaticResource BtnGri}" Padding="16,12"/>
                    <Button Name="SOpreste" Content="Opre&#x219;te" Style="{StaticResource BtnPortocaliu}" Padding="16,12" IsEnabled="False"/>
                  </WrapPanel>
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
              <Button Name="BJurnal" DockPanel.Dock="Right" Content="Ascunde" Style="{StaticResource BtnGri}" Padding="12,4" Margin="0" FontSize="12"/>
              <StackPanel Orientation="Horizontal" VerticalAlignment="Center"><TextBlock Style="{StaticResource Icon}" Text="&#xE9D9;" Foreground="#5eead4" Margin="0,0,8,0"/><TextBlock Text="Jurnal - ce face programul acum" Foreground="#8ba29e" FontWeight="SemiBold"/></StackPanel>
            </DockPanel>
            <TextBox Name="Jurnal" Height="150" Margin="0,10,0,0" IsReadOnly="True" FontFamily="Consolas" FontSize="12" Foreground="#b9cbc7" Background="#081010" BorderThickness="0" VerticalScrollBarVisibility="Auto" TextWrapping="Wrap"/>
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
foreach ($n in 'Stare','StareBox','StareDot','Progres','PanouMagazine','Demo','BPreview','BOprestePreview','BActualizare','BTeste','BPartajare','BLive','BProgram','BSite','BScurtatura','Jurnal','BJurnal','Radacina','BMin','BMax','BClose','TitluPagina','SubtitluPagina','NavAcasa','NavMagazine','NavCampanii','NavSeo','PgAcasa','PgMagazine','PgCampanii','PgSeo','StatOferte','StatMagazine','StatData','StatDataSub','CMagazin','CCauta','CActualizeaza','COpreste','CReia','CRaport','CVerifica','CProgres','CSurse','CCampanii','CUrl','CTitlu','CAdauga','CManual','CComuta','CSterge','CDeschide','CDetalii','STot','SVerifica','STrimite','SViteza','SOpreste','SGSitemap','SGInspect','SGPerf','SRich','SBing','SPageSpeed') { $c[$n] = $win.FindName($n) }
$Pensula = New-Object System.Windows.Media.BrushConverter
function Brush($hex) { return $Pensula.ConvertFromString($hex) }
function Read-Json($f) { if (Test-Path $f) { try { return (Get-Content $f -Raw -Encoding UTF8 | ConvertFrom-Json) } catch { return $null } } return $null }

# ---------- Fereastra: iconita, butoane minimizare / marire / inchidere ----------
function New-IconBitmap($marime) {
  $dv = New-Object System.Windows.Media.DrawingVisual
  $dc = $dv.RenderOpen(); $dc.DrawImage($win.FindResource('IconImg'), (New-Object System.Windows.Rect 0, 0, $marime, $marime)); $dc.Close()
  $bmp = New-Object System.Windows.Media.Imaging.RenderTargetBitmap $marime, $marime, 96, 96, ([System.Windows.Media.PixelFormats]::Pbgra32)
  $bmp.Render($dv)
  return $bmp
}
try { $win.Icon = (New-IconBitmap 64) } catch {}
$c.BMin.Add_Click({ $win.WindowState = 'Minimized' })
$c.BMax.Add_Click({ if ($win.WindowState -eq 'Maximized') { $win.WindowState = 'Normal' } else { $win.WindowState = 'Maximized' } })
$c.BClose.Add_Click({ $win.Close() })
$win.Add_StateChanged({
  if ($win.WindowState -eq 'Maximized') { $c.Radacina.Margin = [System.Windows.Thickness]::new(7); $c.Radacina.BorderThickness = [System.Windows.Thickness]::new(0); $c.BMax.Content = [string][char]0xE923 }
  else { $c.Radacina.Margin = [System.Windows.Thickness]::new(0); $c.Radacina.BorderThickness = [System.Windows.Thickness]::new(1); $c.BMax.Content = [string][char]0xE922 }
})

# ---------- Navigare intre pagini (titlul si descrierea vin din Tag-ul butonului din meniu) ----------
function Show-Pagina($nav) {
  foreach ($p in 'PgAcasa','PgMagazine','PgCampanii','PgSeo') { $c[$p].Visibility = 'Collapsed' }
  $c['Pg' + $nav.Name.Substring(3)].Visibility = 'Visible'
  $t = "$($nav.Tag)".Split('|')
  $c.TitluPagina.Text = $t[0]; $c.SubtitluPagina.Text = $t[1]
}
foreach ($n in 'NavAcasa','NavMagazine','NavCampanii','NavSeo') { $c[$n].Add_Checked({ param($s, $e) Show-Pagina $s }) }
$c.BJurnal.Add_Click({
  if ($c.Jurnal.Visibility -eq 'Visible') { $c.Jurnal.Visibility = 'Collapsed'; $c.BJurnal.Content = 'Arata' }
  else { $c.Jurnal.Visibility = 'Visible'; $c.BJurnal.Content = 'Ascunde' }
})
$c.BSite.Add_Click({ Start-Process 'https://pretino.ro' })

# Scurtatura pe Desktop: porneste programul direct prin wscript (fara nicio fereastra CMD), cu iconita Pretino
$c.BScurtatura.Add_Click({
  try {
    $dirLocal = Join-Path $Root '.pretino-local'; New-Item -ItemType Directory -Force -Path $dirLocal | Out-Null
    $ico = Join-Path $dirLocal 'pretino.ico'
    $enc = New-Object System.Windows.Media.Imaging.PngBitmapEncoder
    $enc.Frames.Add([System.Windows.Media.Imaging.BitmapFrame]::Create((New-IconBitmap 256)))
    $ms = New-Object System.IO.MemoryStream; $enc.Save($ms); $png = $ms.ToArray(); $ms.Dispose()
    $fs = [System.IO.File]::Create($ico); $bw = New-Object System.IO.BinaryWriter $fs
    $bw.Write([uint16]0); $bw.Write([uint16]1); $bw.Write([uint16]1)
    $bw.Write([byte]0); $bw.Write([byte]0); $bw.Write([byte]0); $bw.Write([byte]0)
    $bw.Write([uint16]1); $bw.Write([uint16]32); $bw.Write([uint32]$png.Length); $bw.Write([uint32]22); $bw.Write($png)
    $bw.Close()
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

# ---------- Statistici pe pagina Acasa ----------
function Load-Stats {
  try {
    $f = Join-Path $Root 'data\oferte.json'
    if (Test-Path $f) {
      $txt = [System.IO.File]::ReadAllText($f)
      $script:NrPeMagazin = @{}; $tot = 0
      foreach ($mm in [regex]::Matches($txt, '"magazin"\s*:\s*"([^"]+)"')) { $k = $mm.Groups[1].Value; $script:NrPeMagazin[$k] = 1 + [int]$script:NrPeMagazin[$k]; $tot++ }
      $c.StatOferte.Text = ('{0:N0}' -f $tot)
    }
    $mag = Read-Json (Join-Path $Root 'data\magazine.json')
    if ($mag) { $c.StatMagazine.Text = "$(@($mag | Where-Object { $_.activ -and $_.sursa }).Count)" }
    $a = Read-Json (Join-Path $Root 'data\actualizat.json')
    if ($a -and $a.la) {
      $d = ([DateTimeOffset]::Parse("$($a.la)")).LocalDateTime
      $c.StatData.Text = $d.ToString('dd.MM.yyyy  HH:mm')
      $h = [int]((Get-Date) - $d).TotalHours
      $c.StatDataSub.Text = if ($h -lt 1) { 'ultima actualizare - acum cateva minute' } elseif ($h -lt 48) { "ultima actualizare - acum $h ore" } else { "ultima actualizare - acum $([int]($h / 24)) zile" }
      $c.StatDataSub.Foreground = if ($h -ge 30) { Brush '#fbbf24' } else { Brush '#8ba29e' }
    }
  } catch {}
}

function Set-Busy($busy) { foreach ($n in 'BPreview','BActualizare','BTeste','BPartajare','BLive','BProgram','STot','SVerifica','STrimite','SViteza') { $c[$n].IsEnabled = -not $busy }; $c.SOpreste.IsEnabled = $busy; foreach ($b in $c.PanouMagazine.Children) { $b.IsEnabled = -not $busy } }

function Start-Task($nume, $comanda) {
  if ($script:Proc -and -not $script:Proc.HasExited) { return }
  $script:LogFile = Join-Path $LogDir ("{0}-{1}.txt" -f $nume, (Get-Date -Format 'yyyyMMdd-HHmmss'))
  $c.Stare.Text = "Ruleaza: $nume..."
  Set-Busy $true
  $script:Proc = Start-Process -FilePath 'cmd.exe' -ArgumentList "/c cd /d `"$Root`" && $comanda > `"$script:LogFile`" 2>&1" -WindowStyle Hidden -PassThru
}

function Set-CuloareStare {
  $t = "$($c.Stare.Text)"
  $col = '#16a34a'
  if ($t -match 'Oprit') { $col = '#ea580c' }
  elseif ($t -match 'eroare|esuat|invalid') { $col = '#dc2626' }
  elseif ($t -match 'ASTEPT|Alege') { $col = '#ea580c' }
  elseif ($t -match 'Ruleaza|ruleaza|Opresc|pornita') { $col = '#3b82f6' }
  $b = Brush $col
  $c.StareBox.BorderBrush = $b; $c.StareDot.Fill = $b
  $ocupat = ($script:Proc -and -not $script:Proc.HasExited) -or ($script:ProcC -and -not $script:ProcC.HasExited)
  $c.Progres.Visibility = if ($ocupat) { 'Visible' } else { 'Hidden' }
}

$timer = New-Object System.Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(700)
$timer.Add_Tick({
  Set-CuloareStare
  if ($script:LogFile -and (Test-Path $script:LogFile)) {
    try { $c.Jurnal.Text = (Get-Content $script:LogFile -Raw -Encoding UTF8 -ErrorAction Stop); $c.Jurnal.ScrollToEnd() } catch {}
  }
  if ($script:Proc -and $script:Proc.HasExited) {
    $c.Stare.Text = if ($script:Oprit) { 'Oprit de tine.' } elseif ($script:Proc.ExitCode -eq 0) { 'Terminat cu succes.' } else { "Terminat cu eroare (cod $($script:Proc.ExitCode))." }
    $script:Proc = $null; $script:Oprit = $false; Set-Busy $false
    Load-Stats; Load-PanouMagazine
    if ($script:DupaProgram) {
      $script:DupaProgram = $false
      $vNou = (Get-Content (Join-Path $Root 'versiune-program.txt') -ErrorAction SilentlyContinue | Select-Object -First 1)
      if ($vNou -and $vNou -ne $AppVersion) {
        $r = [System.Windows.MessageBox]::Show("Versiune noua: v$vNou (acum v$AppVersion). Repornesc programul acum?", 'Actualizare program', 'YesNo', 'Question')
        if ($r -eq 'Yes') {
          $vbs = Join-Path $PSScriptRoot 'Porneste-ascuns.vbs'
          if (Test-Path $vbs) { Start-Process -FilePath 'wscript.exe' -ArgumentList "//nologo `"$vbs`"" } else { Start-Process -FilePath (Join-Path $Root 'Pretino.bat') }
          $win.Close()
        }
      } else { $c.Stare.Text = "Programul e la zi (v$AppVersion)." }
    }
  }
})
$timer.Start()

# La pornire: aduce ultimele modificari ale proiectului Pretino (doar fast-forward, nu atinge alt proiect)
if (Test-Path (Join-Path $Root '.git')) {
  try { Push-Location $Root; git pull --rebase --autostash -q 2>$null; Pop-Location } catch { Pop-Location }
}

$c.BPreview.Add_Click({
  if ($script:Preview -and -not $script:Preview.HasExited) { Start-Process 'http://localhost:3100'; return }
  $flag = if ($c.Demo.IsChecked) { '--demo' } else { '' }
  $b = Start-Process -FilePath 'cmd.exe' -ArgumentList "/c cd /d `"$Root`" && bun scripts/build.js $flag" -WindowStyle Hidden -PassThru -Wait
  if ($b.ExitCode -ne 0) { $c.Stare.Text = 'Build esuat - vezi testele.'; return }
  $script:Preview = Start-Process -FilePath 'cmd.exe' -ArgumentList "/c cd /d `"$Root`" && bun scripts/serve.js" -WindowStyle Hidden -PassThru
  Start-Sleep -Milliseconds 1200
  Start-Process 'http://localhost:3100'
  $c.Stare.Text = 'Previzualizare pornita: http://localhost:3100'
})
$c.BOprestePreview.Add_Click({
  if ($script:Preview -and -not $script:Preview.HasExited) { & taskkill /PID $script:Preview.Id /T /F | Out-Null }
  $script:Preview = $null; $c.Stare.Text = 'Previzualizare oprita.'
})
$c.BProgram.Add_Click({ $script:DupaProgram = $true; Start-Task 'actualizare-program' 'powershell -NoProfile -ExecutionPolicy Bypass -File scripts\actualizeaza-program.ps1' })
$c.BActualizare.Add_Click({ Start-Task 'actualizare' 'bun scripts/actualizare.js' })
$c.BTeste.Add_Click({ Start-Task 'teste' 'bun scripts/test.js' })
$c.BPartajare.Add_Click({ Start-Task 'imagini-partajare' 'bun scripts/build.js && bun scripts/imagini-partajare.js --n 10' })
$c.BLive.Add_Click({
  $r = [System.Windows.MessageBox]::Show('Actualizez preturile din magazine si public LIVE pe pretino.ro versiunea de pe main?', 'PUBLICA LIVE', 'YesNo', 'Warning')
  if ($r -eq 'Yes') { Start-Task 'publica-live' 'bun scripts/actualizare.js && bun scripts/publica.js --live && (bun scripts/seo-motoare.js --trimite & powershell -NoProfile -ExecutionPolicy Bypass -File scripts\backup-drive.ps1)' }
})

# ---------- SEO si motoare de cautare (ruleaza pe site-ul live; scripts/seo-motoare.js) ----------
$c.STot.Add_Click({ Start-Task 'seo-tot' 'bun scripts/seo-motoare.js --tot' })
$c.SVerifica.Add_Click({ Start-Task 'seo-verifica' 'bun scripts/seo-motoare.js --verifica' })
$c.STrimite.Add_Click({ Start-Task 'seo-trimite' 'bun scripts/seo-motoare.js --trimite' })
$c.SViteza.Add_Click({ Start-Task 'seo-viteza' 'bun scripts/seo-motoare.js --viteza' })
$c.SOpreste.Add_Click({
  if ($script:Proc -and -not $script:Proc.HasExited) {
    $script:Oprit = $true
    & taskkill /PID $script:Proc.Id /T /F | Out-Null
    $c.Stare.Text = 'Opresc...'
  }
})
$c.SGSitemap.Add_Click({ Start-Process 'https://search.google.com/search-console/sitemaps?resource_id=sc-domain%3Apretino.ro' })
$c.SGInspect.Add_Click({ Start-Process 'https://search.google.com/search-console/inspect?resource_id=sc-domain%3Apretino.ro' })
$c.SGPerf.Add_Click({ Start-Process 'https://search.google.com/search-console/performance/search-analytics?resource_id=sc-domain%3Apretino.ro' })
$c.SRich.Add_Click({ Start-Process 'https://search.google.com/test/rich-results?url=https%3A%2F%2Fpretino.ro%2F' })
$c.SBing.Add_Click({ Start-Process 'https://www.bing.com/webmasters' })
$c.SPageSpeed.Add_Click({ Start-Process 'https://pagespeed.web.dev/analysis?url=https%3A%2F%2Fpretino.ro%2F&form_factor=mobile' })

# ---------- Campanii si oferte (modul propriu Pretino; ruleaza in fundal) ----------
$CampLog = $null
$StopFlag = Join-Path $Root '.pretino-local\opreste-campanii.flag'
function Load-Surse {
  $c.CSurse.Items.Clear()
  $cfg = Read-Json (Join-Path $Root 'data\campanii-surse.json')
  if (-not $cfg) { $cfg = Read-Json (Join-Path $Root 'data\campanii-surse.default.json') }
  if (-not $cfg) { return }
  foreach ($s in $cfg.surse) {
    $it = New-Object System.Windows.Controls.ListBoxItem
    $stare = if ($s.activ -eq $false) { '[oprit]' } else { '[activ]' }
    $it.Content = "$stare $($s.magazin) | $($s.url) | $($s.titlu)"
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
    $nev = if ($x.neverificata) { ' (neverificata)' } else { '' }
    $it.Content = "[$($x.stare)]$nev $($x.magazin) | $($x.titlu) | $($x.reducereAnuntata)"
    $it.Tag = $x
    [void]$c.CCampanii.Items.Add($it)
  }
}
$script:UltimaAsteptare = 0
$script:InNotificare = $false
function Show-Progres {
  $p = Read-Json (Join-Path $Root 'logs\campanii-progres.json')
  if (-not $p) { return }
  if ($p.stare -eq 'asteapta_utilizator' -and $p.asteapta -and $p.asteapta.id -ne $script:UltimaAsteptare -and -not $script:InNotificare -and $script:ProcC -and -not $script:ProcC.HasExited) {
    $script:UltimaAsteptare = $p.asteapta.id
    $script:InNotificare = $true
    [System.Media.SystemSounds]::Exclamation.Play()
    $c.Stare.Text = 'Campanii: ASTEPT VERIFICAREA ANTI-BOT - completeaz-o in fereastra de browser deschisa.'
    [void][System.Windows.MessageBox]::Show($win, "Magazinul cere verificare anti-bot ($($p.asteapta.url)).`n`nS-a deschis o fereastra de browser: bifeaza verificarea (si apasa Trimite daca exista).`nDupa aceea programul continua singur. Apasa OK ca sa inchizi acest mesaj.", 'Verificare anti-bot necesara', 'OK', 'Information')
    $script:InNotificare = $false
  }
  $k = $p.contoare
  $m = ''
  foreach ($q in $p.magazine.PSObject.Properties) { $m += "$($q.Name): $($q.Value.stare), $($q.Value.pagini) pagini | " }
  $c.CProgres.Text = "Stare: $($p.stare) | $m" + "Pagini citite: $($k.paginiCitite) | campanii noi: $($k.campaniiNoi) | actualizate: $($k.campaniiActualizate) | produse citite: $($k.produseCitite) | surse noi: $($k.surseNoi) | erori: $($k.erori)"
}
function Set-BusyC($busy) { foreach ($n in 'CCauta','CActualizeaza','CReia') { $c[$n].IsEnabled = -not $busy }; $c.COpreste.IsEnabled = $busy }
function Start-Camp($args2) {
  if ($script:ProcC -and -not $script:ProcC.HasExited) { return }
  $mag = $c.CMagazin.SelectedItem.Content
  $script:CampLog = Join-Path $LogDir ("campanii-{0}.txt" -f (Get-Date -Format 'yyyyMMdd-HHmmss'))
  $script:LogFile = $script:CampLog
  $c.Stare.Text = 'Campanii: ruleaza in fundal...'
  Set-BusyC $true
  $script:ProcC = Start-Process -FilePath 'cmd.exe' -ArgumentList "/c cd /d `"$Root`" && bun scripts/campanii.js $args2 --magazin $mag > `"$script:CampLog`" 2>&1" -WindowStyle Hidden -PassThru
}
function Run-Camp($argList) {
  Push-Location $Root
  try { $o = (& bun scripts/campanii.js @argList 2>&1 | Out-String).Trim() } catch { $o = "$_" }
  Pop-Location
  return $o
}
function Mag-DinUrl($u) { if ($u -match 'pcgarage\.ro') { return 'pcgarage' } else { return $null } }

$campTimer = New-Object System.Windows.Threading.DispatcherTimer
$campTimer.Interval = [TimeSpan]::FromMilliseconds(1200)
$campTimer.Add_Tick({
  Show-Progres; Set-CuloareStare
  if ($script:ProcC -and $script:ProcC.HasExited) {
    $script:ProcC = $null; Set-BusyC $false; Load-Surse; Load-Campanii; Load-Stats
    $c.Stare.Text = 'Campanii: verificare terminata. Vezi raportul pentru ce a ramas neverificat.'
  }
})
$campTimer.Start()
Set-BusyC $false; $c.COpreste.IsEnabled = $false
Load-Surse; Load-Campanii; Show-Progres

# Pagina Magazine: cate un card pentru fiecare magazin din data\magazine.json (actualizare doar daca e pornit + comutator Opreste / Porneste)
function Load-PanouMagazine {
  $c.PanouMagazine.Children.Clear()
  foreach ($m in (Read-Json (Join-Path $Root 'data\magazine.json'))) {
    if (-not $m.sursa) { continue }
    $card = New-Object System.Windows.Controls.Border
    $card.Style = $win.FindResource('Card'); $card.Width = 272; $card.Margin = [System.Windows.Thickness]::new(0,0,14,14)
    $sp = New-Object System.Windows.Controls.StackPanel

    $hdr = New-Object System.Windows.Controls.DockPanel; $hdr.Margin = [System.Windows.Thickness]::new(0,0,0,4)
    $pill = New-Object System.Windows.Controls.Border; $pill.CornerRadius = [System.Windows.CornerRadius]::new(6); $pill.Padding = [System.Windows.Thickness]::new(8,2,8,2); $pill.VerticalAlignment = 'Center'
    $pt = New-Object System.Windows.Controls.TextBlock; $pt.FontSize = 11; $pt.FontWeight = 'Bold'
    if ($m.activ) { $pill.Background = Brush '#12302b'; $pt.Foreground = Brush '#5eead4'; $pt.Text = 'ACTIV' } else { $pill.Background = Brush '#2a1d14'; $pt.Foreground = Brush '#fb923c'; $pt.Text = 'OPRIT' }
    $pill.Child = $pt; [System.Windows.Controls.DockPanel]::SetDock($pill, 'Right'); [void]$hdr.Children.Add($pill)
    $nm = New-Object System.Windows.Controls.TextBlock; $nm.Text = "$($m.nume)"; $nm.FontSize = 17; $nm.FontWeight = 'Bold'; $nm.Foreground = Brush '#f3f8f7'
    [void]$hdr.Children.Add($nm); [void]$sp.Children.Add($hdr)

    $nr = [int]$script:NrPeMagazin["$($m.id)"]
    $info = New-Object System.Windows.Controls.TextBlock; $info.Foreground = Brush '#8ba29e'; $info.Margin = [System.Windows.Thickness]::new(0,0,0,14)
    $info.Text = if ($nr -gt 0) { ('{0:N0} oferte in catalog' -f $nr) } else { 'nicio oferta in catalog' }
    [void]$sp.Children.Add($info)

    $g = New-Object System.Windows.Controls.Grid
    $c1 = New-Object System.Windows.Controls.ColumnDefinition; $c1.Width = [System.Windows.GridLength]::new(1, 'Star')
    $c2 = New-Object System.Windows.Controls.ColumnDefinition; $c2.Width = [System.Windows.GridLength]::Auto
    $g.ColumnDefinitions.Add($c1); $g.ColumnDefinitions.Add($c2)
    $b = New-Object System.Windows.Controls.Button
    $b.Content = 'Actualizeaza'
    $b.Style = if ($m.activ) { $win.FindResource('BtnVerde') } else { $win.FindResource('BtnGri') }
    $b.Tag = $m.id; $b.IsEnabled = [bool]$m.activ; $b.ToolTip = "Actualizeaza doar ofertele $($m.nume)"
    $b.Margin = [System.Windows.Thickness]::new(0,0,8,0)
    $b.Add_Click({ param($s, $e) $id = $s.Tag; Start-Task "actualizare-$id" "bun scripts/actualizare.js --magazin $id" })
    $t = New-Object System.Windows.Controls.Button
    $t.Content = if ($m.activ) { 'Opreste' } else { 'Porneste' }
    $t.Style = if ($m.activ) { $win.FindResource('BtnGri') } else { $win.FindResource('BtnAlbastru') }
    $t.Tag = @($m.id, $(if ($m.activ) { 'off' } else { 'on' }), $m.nume); $t.Margin = [System.Windows.Thickness]::new(0)
    $t.ToolTip = if ($m.activ) { "Scoate temporar $($m.nume) de pe site (la urmatoarea publicare)" } else { "Readuce $($m.nume) pe site (la urmatoarea publicare)" }
    $t.Add_Click({ param($s, $e)
      $v = $s.Tag
      $msg = if ($v[1] -eq 'off') { "Opresti temporar $($v[2])? Ofertele lui dispar de pe site dupa urmatoarea PUBLICA LIVE si nu mai sunt citite la actualizare. Il poti porni oricand." } else { "Pornesti din nou $($v[2])? Ofertele lui revin pe site dupa urmatoarea PUBLICA LIVE." }
      $r = [System.Windows.MessageBox]::Show($msg, 'Magazin', 'YesNo', 'Question')
      if ($r -ne 'Yes') { return }
      Push-Location $Root
      try { $o = (& bun scripts/magazin.js $v[0] $v[1] 2>&1 | Out-String).Trim() } catch { $o = "$_" }
      Pop-Location
      $c.Stare.Text = "$o  Apasa PUBLICA LIVE ca sa se vada pe site."
      Load-PanouMagazine; Load-Stats
    })
    [System.Windows.Controls.Grid]::SetColumn($t, 1)
    [void]$g.Children.Add($b); [void]$g.Children.Add($t)
    [void]$sp.Children.Add($g)
    $card.Child = $sp
    [void]$c.PanouMagazine.Children.Add($card)
  }
}
Load-Stats
Load-PanouMagazine
$c.CCauta.Add_Click({ Start-Camp '--campanii' })
$c.CActualizeaza.Add_Click({ Start-Camp '--complet' })
$c.CReia.Add_Click({ Start-Camp '--complet --reia' })
$c.CVerifica.Add_Click({
  Push-Location $Root
  try { $o = (& bun scripts/deschide-browser.js 2>&1 | Out-String).Trim() } catch { $o = "$_" }
  Pop-Location
  $c.Stare.Text = "$o  (dupa ce site-ul PC Garage se deschide normal, LASA fereastra Chrome deschisa si porneste campaniile)"
})
$c.COpreste.Add_Click({
  New-Item -ItemType Directory -Force -Path (Split-Path $StopFlag) | Out-Null
  Set-Content -Path $StopFlag -Value 'stop'
  $c.Stare.Text = 'Opresc dupa pagina curenta; progresul se salveaza...'
})
$c.CRaport.Add_Click({ $script:LogFile = Join-Path $Root 'rapoarte\ultimul-raport-campanii.txt'; if (-not (Test-Path $script:LogFile)) { $c.Jurnal.Text = 'Niciun raport de campanii inca.' } })
$c.CAdauga.Add_Click({
  $u = $c.CUrl.Text.Trim(); $m = Mag-DinUrl $u
  if (-not $m) { $c.Stare.Text = 'URL invalid: trebuie sa fie pe pcgarage.ro.'; return }
  $c.Stare.Text = (Run-Camp @('--sursa-adauga', $m, $u, $c.CTitlu.Text.Trim())).Split("`n")[0]
  Load-Surse
})
$c.CManual.Add_Click({
  $u = $c.CUrl.Text.Trim(); $m = Mag-DinUrl $u
  if (-not $m) { $c.Stare.Text = 'URL invalid: trebuie sa fie pe pcgarage.ro.'; return }
  $c.Stare.Text = (Run-Camp @('--campanie-manuala', $m, $u, $c.CTitlu.Text.Trim())).Split("`n")[0]
  Load-Campanii
})
$c.CComuta.Add_Click({
  $it = $c.CSurse.SelectedItem; if (-not $it) { $c.Stare.Text = 'Alege o sursa din lista.'; return }
  $act = if ($it.Tag.activ -eq $false) { '--sursa-activeaza' } else { '--sursa-dezactiveaza' }
  [void](Run-Camp @($act, $it.Tag.id)); Load-Surse
})
$c.CSterge.Add_Click({
  $it = $c.CSurse.SelectedItem; if (-not $it) { $c.Stare.Text = 'Alege o sursa din lista.'; return }
  $r = [System.Windows.MessageBox]::Show("Stergi sursa $($it.Tag.url)?", 'Sterge sursa', 'YesNo', 'Question')
  if ($r -eq 'Yes') { [void](Run-Camp @('--sursa-sterge', $it.Tag.id)); Load-Surse }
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

$win.Add_Closed({ if ($script:ProcC -and -not $script:ProcC.HasExited) { New-Item -ItemType Directory -Force -Path (Split-Path $StopFlag) | Out-Null; Set-Content -Path $StopFlag -Value 'stop' }; if ($script:Preview -and -not $script:Preview.HasExited) { & taskkill /PID $script:Preview.Id /T /F | Out-Null } })
[void]$win.ShowDialog()
