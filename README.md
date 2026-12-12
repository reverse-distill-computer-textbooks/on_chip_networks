# On-Chip Networks: study guide

Independent companion to Natalie Enright Jerger and Li-Shiuan Peh, *On-Chip Networks*, Morgan & Claypool, Synthesis Lectures on Computer Architecture #8, 2009. Original paperback ISBN 9781598295849; electronic ISBN 9781598295856; [original DOI](https://doi.org/10.2200/S00209ED1V01Y200907CAC008). This guide follows the seven-chapter first edition ([Springer reissue](https://link.springer.com/book/10.1007/978-3-031-01725-4); [KAIST catalogue](https://library.kaist.ac.kr/search/ctlgSearch/posesn/view.do?bibctrlno=574461&se=b0&ty=B)), not the 2017 edition with Tushar Krishna. Section numbering was checked against the 2009 printed contents. The explanations, diagrams, examples and exercises are new.

Start with [the study map and labs](start.md) or [chapter index](CHAPTERS.md).

## Read locally

```sh
python3 -m http.server 8000
```

Open http://localhost:8000/. One manifest drives the chapter index and searchable reader. The reader pins its CDN script versions; the Markdown and labs can also be read without the reader. The [canonical Pages address](https://reverse-distill-computer-textbooks.github.io/on_chip_networks/) applies if deployed; this repository does not enable Pages.

## Run and verify

```sh
python3 examples/python/mesh.py
python3 -m unittest discover -s tests -v
rustc --edition=2021 examples/rust/mesh.rs -o /tmp/noc-mesh
/tmp/noc-mesh
rustc --edition=2021 --test examples/rust/mesh.rs -o /tmp/noc-mesh-test
/tmp/noc-mesh-test
iverilog -g2012 -s tb_credit_link -o /tmp/noc-credit examples/systemverilog/credit_link.sv examples/systemverilog/tb_credit_link.sv
vvp /tmp/noc-credit
```

The Python and Rust examples count directed route loads; they are not a cycle-accurate network simulator. The SystemVerilog example models one synchronous credit-controlled link, not a complete router. The testbench checks bounded traces against an independent scoreboard; it is simulation, not a liveness proof, synthesis result, or timing measurement.

[License](LICENSE) applies to original material in this repository, not to the book.
