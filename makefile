.SUFFIXES:

WORK ?= work
SRCDIR  ?= src
TESTDIR ?= test
OUTDIR  ?= out
WORKDIR ?= build
VHDLSTD ?= 08

# https://stackoverflow.com/questions/2483182/recursive-wildcards-in-gnu-make/18258352#18258352
rwildcard=$(foreach d,$(wildcard $(1:=/*)),$(call rwildcard,$d,$2) $(filter $(subst *,%,$2),$d))

VHDLFLAGS = --std=$(VHDLSTD) --work=$(WORK)

SRCFILES = $(strip $(call rwildcard, $(SRCDIR), *.vhd))

TESTFILES = $(strip $(wildcard $(TESTDIR)/*.vhd))

CONTENTFILE = $(WORKDIR)/$(WORK)-obj$(VHDLSTD).cf

.PHONY: help clean

define HELP_TEXT =
Uso:
	make help : Muestra este mensaje
	make $(OUTDIR)/<entidad>.ghw : ejecuta la simulación definida en la entidad <entidad> y guarda el resultado en $(OUTDIR)/<entidad>.ghw
	make clean : borra todos los archivos generados en $(OUTDIR) y $(SIMDIR)
endef

help:
	@echo $(info $(HELP_TEXT))

clean:
ifneq ($(wildcard $(OUTDIR)/*),)
	rm $(wildcard $(OUTDIR)/*)
endif
ifneq ($(wildcard $(WORKDIR)/*),)
	rm -r $(wildcard $(WORKDIR)/*)
endif

$(OUTDIR):
	mkdir -p $(OUTDIR)
$(WORKDIR):
	mkdir -p $(WORKDIR)

$(CONTENTFILE): $(SRCFILES) $(TESTFILES) | $(WORKDIR)
	cd $(WORKDIR) && ghdl -i $(VHDLFLAGS) $(abspath $(SRCFILES)) $(abspath $(TESTFILES))

$(OUTDIR)/%.ghw: $(CONTENTFILE) | $(OUTDIR)
	cd $(WORKDIR) && ghdl -m $(VHDLFLAGS) $(*F)
	cd $(WORKDIR) && ghdl -r $(VHDLFLAGS) $(*F) --wave=../$(OUTDIR)/$(*F).ghw 2>&1 | tee $(*F).log

