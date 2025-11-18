#!/usr/bin/perl

# Verificar argumentos de línea de comando
if ($ARGV[1] eq "-code") {
    $CODEGEN = 1;
} else {
    $CODEGEN = 0;
}

# Variables globales
my $pc = 5;  # PC inicial (después del boot code)
my %labels = ();  # Hash para almacenar las etiquetas
my @instructions = ();  # Array para almacenar instrucciones temporalmente

# Abrir archivo de entrada
my $filename = $ARGV[0];
open(FP, "$filename") or die "No se puede abrir $filename: $!";

# Generar el boot code inicial
print "0x00000000\n" for (1..5);

# Primera pasada: recolectar etiquetas
while(<FP>) {
    chomp;
    next if /^\s*#/;  # Saltar comentarios
    s/\s+/ /g;        # Normalizar espacios
    s/^\s+//;         # Eliminar espacios iniciales
    s/\s+$//;         # Eliminar espacios finales
    next unless $_;    # Saltar líneas vacías
    
    # Si es una etiqueta
    if (/^(\w+):/) {
        $labels{$1} = $pc;
        printf STDERR "Label %s = %d\n", $1, $pc if !$CODEGEN;
        next;
    }
    
    # Guardar la instrucción para la segunda pasada
    push @instructions, $_;
    $pc++;
}

# Reset del archivo y PC para segunda pasada
seek(FP, 0, 0);
$pc = 5;

# Segunda pasada: generar código
foreach my $inst (@instructions) {
    next if $inst =~ /^\s*#/;  # Saltar comentarios
    next unless $inst;         # Saltar líneas vacías
    
    my ($opcode, $destC, $sourceA, $sourceB) = split(/ /,$inst);
    $destC =~ s/R//g if $destC;
    $sourceA =~ s/R//g if $sourceA;
    $sourceB =~ s/R//g if $sourceB;

    if ($opcode =~ /\bbeq\b/) {
        printf "0x10";
        my $target = exists $labels{$sourceB} ? $labels{$sourceB} - $pc : $sourceB;
        printf "%01x%01x%04x", $destC, $sourceA, $target;
    }
    elsif ($opcode =~ /\bblt\b/) {
        printf "0x14";
        # Para blt, el target debe ser relativo
        my $target = exists $labels{$sourceB} ? $labels{$sourceB} - $pc : $sourceB;
        printf "%01x%01x%04x", $destC, $sourceA, $target;
    }
    elsif ($opcode =~ /\bj\b/) {
        printf "0x16";
        if (exists $labels{$destC}) {
            # Para j loop, usamos la dirección absoluta de la etiqueta
            printf "%06x", $labels{$destC};
            printf STDERR "Jump to label %s at address %d\n", $destC, $labels{$destC} if !$CODEGEN;
        } else {
            printf "%06x", $destC;
        }
    }
    elsif ($opcode =~ /\bmovi\b/) {
        printf "0xf1";
        printf "%01x%05x", $destC, $sourceA;
    }
    elsif ($opcode =~ /\bldpid\b/) {
        printf "0xf0";
        printf "%06x", $destC;
    }
    elsif ($opcode =~ /\bsub\b/) {
        printf "0x04";
        printf "%01x%01x%01x000", $destC, $sourceA, $sourceB;
    }
    elsif ($opcode =~ /\bsw\b/) {
        printf "0x4e";
        printf "%01x%01x%04x", $destC, $sourceA, $sourceB;
    }
    elsif ($opcode =~ /\bhalt\b/) {
        printf "0xff000000";
    }
    
    if ($CODEGEN) {
        printf "\n";
    } else {
        printf "\t/* %s * pc = 0x%x=%d/\n", $_, $pc, $pc;
        printf STDERR "Generated instruction at PC=%d\n", $pc if !$CODEGEN;
    }
    $pc++;
}

printf "0xffffffff\n";
close(FP);